#!/bin/bash

# Builds a new Hack Attack VM on Azure running the network test (nettest/)
# Does NOT touch DNS - point DNS at the new VM by hand, then get the cert (printed at the end)

# run from WSL in the infra folder: ./infra.sh

domain=game.example.com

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
vnet=vnet${int}
subnet=subnet${int}
publicIPName=publicIP${int}
nsgname=nsg${int}
nicName=nic${int}

az group create \
   --name ${rg} \
   --location ${region}

az network vnet create \
    --resource-group ${rg} \
    --name ${vnet} \
    --subnet-name ${subnet}

az network nsg create \
    --resource-group ${rg} \
    --name ${nsgname}

az network nsg rule create \
    --resource-group ${rg} \
    --nsg-name ${nsgname} \
    --name nsgGroupRuleSSH22 \
    --protocol tcp \
    --priority 998 \
    --destination-port-range 22 \
    --access allow

az network nsg rule create \
    --resource-group ${rg} \
    --nsg-name ${nsgname} \
    --name nsgGroupRuleWeb80 \
    --protocol tcp \
    --priority 1001 \
    --destination-port-range 80 \
    --access allow

az network nsg rule create \
    --resource-group ${rg} \
    --nsg-name ${nsgname} \
    --name nsgGroupRuleWeb443 \
    --protocol tcp \
    --priority 1002 \
    --destination-port-range 443 \
    --access allow

# public IP (Standard sku is static) and associate with the given DNS name
az network public-ip create \
    --resource-group ${rg} \
    --name ${publicIPName} \
    --sku Standard \
    --zone 1 \
    --dns-name ${dnsname}

az network nic create \
    --resource-group ${rg} \
    --name ${nicName} \
    --vnet-name ${vnet} \
    --subnet ${subnet} \
    --public-ip-address ${publicIPName} \
    --network-security-group ${nsgname}

# admin username defaults to my local username (dave)
az vm create \
    --resource-group ${rg} \
    --name ${vmname} \
    --location ${region} \
    --nics ${nicName} \
    --image ${image} \
    --ssh-key-values @~/.ssh/id_rsa_azure.pub \
    --size Standard_B1ms
    # --size Standard_B1ms # £13 (2GB and 1CPU)

# installs nginx, certbot, uv, clones the repo and starts the network test
az vm run-command invoke \
    -g ${rg} \
    -n ${vmname} \
    --command-id RunShellScript \
    --scripts @setup-server.sh

# delete old builds in the background - only groups named exactly HackAttack<number>, never the one just built
# nothing on the VM is kept, so this is safe
for g in $(az group list --query "[].name" -o tsv | grep -E '^HackAttack[0-9]+$'); do
  if [ "$g" != "${rg}" ]; then
    az group delete --name $g --yes --no-wait
  fi
done

set +x

host=dave@${dnsname}.${region}.cloudapp.azure.com
echo ""
echo "Built ${rg}"
echo "ssh -i ~/.ssh/id_rsa_azure -o StrictHostKeyChecking=no ${host}"
echo "Check (plain http, before DNS): http://${dnsname}.${region}.cloudapp.azure.com/"
echo "Then point ${domain} at ${dnsname}.${region}.cloudapp.azure.com (CNAME, DNS only)"
echo "Then on the VM, once DNS has moved:"
echo "  sudo certbot --nginx --non-interactive --agree-tos --register-unsafely-without-email --redirect -d ${domain}"
