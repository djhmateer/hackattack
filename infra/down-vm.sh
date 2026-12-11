#!/bin/bash

# Deletes every Hack Attack VM built by infra.sh - all resource groups named exactly HackAttack<number>
# Nothing on the VMs is kept, so this is safe

# run from WSL: ./down-vm.sh

set -x

for g in $(az group list --query "[].name" -o tsv | grep -E '^HackAttack[0-9]+$'); do
  az group delete --name $g --yes --no-wait
done
