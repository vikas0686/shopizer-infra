#!/bin/bash
set -e

echo "==================================="
echo "Shopizer Application Deployment"
echo "==================================="

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$(dirname "$SCRIPT_DIR")")"
ANSIBLE_DIR="$PROJECT_ROOT/infra/ansible"

# Check if VM is running
if ! docker ps | grep -q shopizer-vm; then
    echo "❌ Error: shopizer-vm container not running"
    echo "Run ./scripts/setup-vm.sh first"
    exit 1
fi

# Download artifact
echo "Download artifact from GitHub Actions:"
echo "URL: https://github.com/vikas0686/shopizer/actions/runs/22440516044/artifacts/5671232756"
echo ""
read -p "Press Enter after downloading to ~/Downloads/..."

# Extract and copy artifact
echo ""
echo "Uploading artifact to VM..."
cd ~/Downloads
if [ ! -f "shopizer-jar.zip" ]; then
    echo "❌ Error: shopizer-jar.zip not found in ~/Downloads/"
    exit 1
fi

unzip -o shopizer-jar.zip -d /tmp/shopizer-deploy 2>/dev/null
docker cp /tmp/shopizer-deploy/shopizer.jar shopizer-vm:/tmp/shopizer.jar
rm -rf /tmp/shopizer-deploy
echo "✅ Artifact uploaded"

# Deploy application
echo ""
echo "Deploying application..."
cd "$ANSIBLE_DIR"
ansible-playbook -i inventory/hosts \
  -e @group_vars/all.yml \
  -e 'local_jar=/tmp/shopizer.jar' \
  playbooks/deploy.yml

echo ""
echo "Waiting for application to start..."
sleep 10

echo ""
echo "==================================="
echo "✅ Deployment Complete!"
echo "==================================="
echo ""
echo "Access:"
echo "  Application: http://localhost:8080"
echo "  API: http://localhost:8080/swagger-ui.html"
echo ""
echo "Manage:"
echo "  Logs: docker exec shopizer-vm tail -f /opt/shopizer/shared/logs/shopizer.log"
echo "  Restart: docker restart shopizer-vm"
echo "  Stop: docker stop shopizer-vm && colima stop"
