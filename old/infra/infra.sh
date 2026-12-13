#!/bin/bash

# Builds a new Hack Attack VM on Azure running the network test (nettest/)
# Served over https on the VM's Azure name (hackattack<N>.westeurope.cloudapp.azure.com)

# run from WSL in the infra folder: ./infra.sh

# The VM clones main from GitHub, so only build when everything is committed and pushed
if [ -n "$(git status --porcelain)" ]; then
  echo "Uncommitted changes - commit and push first"
  exit 1
fi

git fetch origin main
if [ "$(git rev-parse HEAD)" != "$(git rev-parse origin/main)" ]; then
  echo "Local HEAD is not the same as origin/main - push (or pull) first"
  exit 1
fi

set -x

# Ubuntu 26.04 LTS - check with:
# az vm image list --publisher Canonical --offer ubuntu-26_04-lts --all -o table
image=Canonical:ubuntu-26_04-lts:server:latest

# Generate a random suffix between 1 and 1000
int=$(shuf -i 1-1000 -n 1)

rg=HackAttack${int}

# Don't put capitals in dns name below and it needs to be unique (ie not used in azure at the moment)
dnsname=hackattack${int}

region=westeurope
vmname=${dnsname}vm
fqdn=${dnsname}.${region}.cloudapp.azure.com

az group create \
   --name ${rg} \
   --location ${region}

# az vm create makes the vnet, NSG (SSH open) and public IP itself
# public IP must be Standard - Azure retired Basic (dynamic) IPs in 2025
# admin username defaults to my local username (dave)
az vm create \
    --resource-group ${rg} \
    --name ${vmname} \
    --location ${region} \
    --image ${image} \
    --ssh-key-values @~/.ssh/id_rsa_azure.pub \
    --size Standard_B1ls \
    --storage-sku StandardSSD_LRS \
    --public-ip-sku Standard \
    --public-ip-address-dns-name ${dnsname}
    # --size Standard_B1ls  # about £3 (0.5GB and 1CPU) - setup-server.sh adds swap so apt and snap fit

az vm open-port \
    --resource-group ${rg} \
    --name ${vmname} \
    --port 80,443 \
    --priority 1001

# installs nginx, uv, clones the repo, starts the network test and gets the cert for ${fqdn}
az vm run-command invoke \
    -g ${rg} \
    -n ${vmname} \
    --command-id RunShellScript \
    --scripts @setup-server.sh \
    --parameters ${fqdn}

# delete old builds in the background - only groups named exactly HackAttack<number>, never the one just built
# nothing on the VM is kept, so this is safe
for g in $(az group list --query "[].name" -o tsv | grep -E '^HackAttack[0-9]+$'); do
  if [ "$g" != "${rg}" ]; then
    az group delete --name $g --yes --no-wait
  fi
done

set +x

# run-command reports success even when the setup script fails, so check the site really answers over https
echo ""
if curl -sf https://${fqdn}/stats > /dev/null; then
  echo "OK - https://${fqdn}/ is answering"
else
  echo "FAILED - https://${fqdn}/ is not answering, check the run-command output above"
fi

echo ""
echo "Built ${rg}"
echo "ssh -i ~/.ssh/id_rsa_azure -o StrictHostKeyChecking=no dave@${fqdn}"
echo "Big Screen: https://${fqdn}/"
echo "Controller: https://${fqdn}/c"
echo "Delete when done: az group delete --name ${rg} --yes --no-wait"
