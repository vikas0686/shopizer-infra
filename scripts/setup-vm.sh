#!/bin/bash
set -e

echo "==================================="
echo "Shopizer VM Setup"
echo "==================================="

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$(dirname "$SCRIPT_DIR")")"
ANSIBLE_DIR="$PROJECT_ROOT/infra/ansible"

# Install prerequisites
if ! command -v ansible &> /dev/null; then
    echo "Installing Ansible..."
    brew install ansible
fi

if ! command -v colima &> /dev/null; then
    echo "Installing Colima..."
    brew install colima docker
fi

brew install hudochenkov/sshpass/sshpass 2>/dev/null || true

# Start Colima
echo "Starting Colima VM..."
colima start --cpu 4 --memory 8 --disk 50 --arch x86_64 2>/dev/null || echo "✅ Colima running"

# Build container image
echo "Building container image..."
cat > /tmp/Dockerfile.shopizer << 'EOF'
FROM eclipse-temurin:17-jdk-jammy

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update -qq && \
    apt-get install -y -qq \
    python3 openssh-server sudo \
    mariadb-server mariadb-client \
    && apt-get clean && rm -rf /var/lib/apt/lists/*

RUN mkdir /var/run/sshd && \
    echo 'root:password' | chpasswd && \
    sed -i 's/#PermitRootLogin prohibit-password/PermitRootLogin yes/' /etc/ssh/sshd_config

RUN mkdir -p /var/lib/mysql /var/run/mysqld /var/log/mysql /opt/shopizer && \
    chown -R mysql:mysql /var/lib/mysql /var/run/mysqld /var/log/mysql

RUN mysql_install_db --user=mysql --datadir=/var/lib/mysql

EXPOSE 22 8080 3306

CMD ["/usr/sbin/sshd", "-D"]
EOF

docker build -t shopizer-base -f /tmp/Dockerfile.shopizer /tmp
echo "✅ Image built"

# Run container
echo "Starting container..."
docker rm -f shopizer-vm 2>/dev/null || true
docker run -d \
  --name shopizer-vm \
  -p 2222:22 \
  -p 8080:8080 \
  -p 3306:3306 \
  shopizer-base

sleep 3
echo "✅ Container running"

# Configure Ansible inventory
cat > "$ANSIBLE_DIR/inventory/hosts" << EOF
[shopizer]
shopizer-vm ansible_host=127.0.0.1 ansible_port=2222 ansible_user=root ansible_password=password ansible_ssh_common_args='-o StrictHostKeyChecking=no'

[shopizer:vars]
ansible_python_interpreter=/usr/bin/python3
EOF

# Provision infrastructure
echo "Provisioning infrastructure..."
cd "$ANSIBLE_DIR"
ansible-playbook -i inventory/hosts \
  -e @group_vars/all.yml \
  playbooks/provision.yml

echo ""
echo "✅ VM Setup Complete!"
echo ""
echo "Access:"
echo "  SSH: ssh -p 2222 root@localhost (password: password)"
echo "  MySQL: mysql -h 127.0.0.1 -P 3306 -u root -ppassword"
echo ""
echo "Next: Run ./scripts/deploy-app.sh to deploy application"
