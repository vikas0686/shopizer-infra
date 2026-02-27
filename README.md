# Shopizer Infrastructure as Code - Complete Guide

Complete infrastructure provisioning for Shopizer using Ansible and Colima VM.

---

## Table of Contents

1. [Overview](#overview)
2. [Prerequisites](#prerequisites)
3. [Quick Start](#quick-start)
4. [Directory Structure](#directory-structure)
5. [Configuration](#configuration)
6. [Deployment Options](#deployment-options)
7. [Service Management](#service-management)
8. [Colima VM](#colima-vm)
9. [Monitoring](#monitoring)
10. [Rollback](#rollback)
11. [Troubleshooting](#troubleshooting)

---

## Overview

This infrastructure setup provides:

✅ **Complete automation** - One command provisioning  
✅ **Production ready** - Systemd/LaunchDaemon services  
✅ **CI/CD integration** - Deploy from GitHub Actions artifacts  
✅ **Rollback support** - Versioned releases  
✅ **Multi-platform** - macOS and Linux  
✅ **VM support** - Optional Colima VM  

### What's Included

**Ansible Playbooks:**
- `provision.yml` - Complete infrastructure setup (Java, MySQL, app structure)
- `deploy.yml` - Application deployment from GitHub Actions or local build

**Ansible Roles:**
- `java` - Install and configure Java 17
- `mysql` - Install MySQL, create database
- `shopizer` - Setup application directories, systemd/LaunchDaemon service

**Scripts:**
- `provision.sh` - One-command infrastructure provisioning
- `deploy.sh` - Deploy application from various sources
- `colima.sh` - Manage Colima VM (start/stop/status)

**Configuration:**
- `group_vars/all.yml` - All configuration variables
- `inventory/hosts` - Ansible inventory
- `templates/` - Service files, database config

### What Gets Provisioned

- ✅ Java 17 runtime (Temurin)
- ✅ MySQL 8.0 database with SALESMANAGER database
- ✅ Application structure at `/opt/shopizer`
- ✅ LaunchDaemon/systemd service (auto-start)
- ✅ Log management
- ✅ Release versioning

---

## Prerequisites

### Install Required Tools

```bash
# Install Ansible
brew install ansible

# Install Colima (optional - for VM-based deployment)
brew install colima

# Install Docker CLI (optional)
brew install docker
```

---

## Quick Start

### 1. Provision Infrastructure (One-time)

```bash
# Run provisioning
./infra/scripts/provision.sh
```

This will:
- ✅ Install Java 17
- ✅ Install and configure MySQL
- ✅ Create application directories
- ✅ Setup systemd/LaunchDaemon service

### 2. Deploy Application

**Option A: Deploy local build**
```bash
# Build first
./mvnw clean install -DskipTests

# Deploy
./infra/scripts/deploy.sh --local
```

**Option B: Deploy from GitHub Actions**
```bash
# Download artifact from GitHub Actions, then:
./infra/scripts/deploy.sh --jar /path/to/downloaded/shopizer.jar
```

### 3. Access Application

```bash
# Open browser
open http://localhost:8080

# API documentation
open http://localhost:8080/swagger-ui.html
```

### 4. Verify Setup

```bash
# Check MySQL
mysql -u root -ppassword -e "SHOW DATABASES;"

# Check Java
java -version

# Check application
curl http://localhost:8080/actuator/health
```

---

## Directory Structure

```
infra/
├── README.md                    # This documentation
├── ansible/
│   ├── requirements.yml        # Ansible dependencies
│   ├── inventory/
│   │   └── hosts              # Inventory file
│   ├── group_vars/
│   │   └── all.yml            # Variables
│   ├── playbooks/
│   │   ├── provision.yml      # Provisioning playbook
│   │   └── deploy.yml         # Deployment playbook
│   └── roles/
│       ├── java/              # Java role
│       │   └── tasks/main.yml
│       ├── mysql/             # MySQL role
│       │   └── tasks/main.yml
│       └── shopizer/          # Shopizer role
│           ├── tasks/main.yml
│           ├── handlers/main.yml
│           └── templates/
│               ├── database.properties.j2
│               ├── shopizer.service.j2          # Linux systemd
│               └── com.shopizer.app.plist.j2    # macOS LaunchDaemon
└── scripts/
    ├── provision.sh           # Provisioning script
    ├── deploy.sh              # Deployment script
    └── colima.sh              # Colima management
```

### Application Structure (After Provisioning)

```
/opt/shopizer/
├── releases/                  # Timestamped releases
│   ├── 1234567890/
│   └── 1234567891/
├── current -> releases/1234567891/  # Symlink to active release
└── shared/
    ├── logs/                 # Application logs
    ├── files/                # Uploaded files
    └── database.properties   # DB configuration
```

---

## Configuration

Edit `infra/ansible/group_vars/all.yml` to customize:

```yaml
# Application Configuration
app_name: shopizer
app_port: 8080
app_home: /opt/shopizer
java_opts: "-Xms512m -Xmx2g -XX:+UseG1GC"

# Database Configuration
db_host: localhost
db_port: 3306
db_name: SALESMANAGER
db_user: root
db_password: password

# Spring Profile
spring_profile: local

# Deployment Configuration
keep_releases: 5  # Number of old releases to keep

# GitHub Configuration (for artifact download)
github_repo: vikas0686/shopizer
github_token: ""  # Set via environment variable
```

---

## Deployment Options

### 1. Local Build
```bash
./mvnw clean install -DskipTests
./infra/scripts/deploy.sh --local
```

### 2. Specific JAR File
```bash
./infra/scripts/deploy.sh --jar /path/to/shopizer.jar
```

### 3. GitHub Actions Artifact
```bash
# Download artifact from:
# https://github.com/vikas0686/shopizer/actions/runs/.../artifacts/...

# Extract and deploy
unzip shopizer-jar.zip
./infra/scripts/deploy.sh --jar shopizer.jar
```

### Deployment Script Usage

```bash
# Show help
./infra/scripts/deploy.sh --help

# Deploy from local build
./infra/scripts/deploy.sh --local

# Deploy from specific JAR
./infra/scripts/deploy.sh --jar /path/to/shopizer.jar

# Deploy from GitHub Actions artifact URL
./infra/scripts/deploy.sh --artifact-url https://github.com/.../artifacts/...
```

---

## Service Management

### macOS (LaunchDaemon)

```bash
# Start service
launchctl load ~/Library/LaunchAgents/com.shopizer.app.plist

# Stop service
launchctl unload ~/Library/LaunchAgents/com.shopizer.app.plist

# View logs
tail -f /opt/shopizer/shared/logs/shopizer.log

# View error logs
tail -f /opt/shopizer/shared/logs/shopizer-error.log

# Check if running
lsof -i :8080
```

### Linux (systemd)

```bash
# Start service
sudo systemctl start shopizer

# Stop service
sudo systemctl stop shopizer

# Restart service
sudo systemctl restart shopizer

# Check status
sudo systemctl status shopizer

# Enable auto-start
sudo systemctl enable shopizer

# View logs
journalctl -u shopizer -f
```

---

## Colima VM (Optional)

For VM-based deployment with isolation:

### Start Colima VM

```bash
# Start VM with resources
./infra/scripts/colima.sh start

# Or manually
colima start --cpu 4 --memory 8 --disk 50
```

### Manage Colima

```bash
# Check status
./infra/scripts/colima.sh status

# SSH into VM
./infra/scripts/colima.sh ssh

# Stop VM
./infra/scripts/colima.sh stop

# Restart VM
./infra/scripts/colima.sh restart

# Delete VM
./infra/scripts/colima.sh delete

# View logs
./infra/scripts/colima.sh logs
```

---

## Monitoring

### Application Logs

```bash
# View application logs
tail -f /opt/shopizer/shared/logs/shopizer.log

# View error logs
tail -f /opt/shopizer/shared/logs/shopizer-error.log

# Search logs
grep "ERROR" /opt/shopizer/shared/logs/shopizer.log
```

### Health Checks

```bash
# Application health
curl http://localhost:8080/actuator/health

# Check if running
lsof -i :8080

# Process info
ps aux | grep shopizer
```

### Database Monitoring

```bash
# Show databases
mysql -u root -ppassword -e "SHOW DATABASES;"

# Show tables
mysql -u root -ppassword SALESMANAGER -e "SHOW TABLES;"

# Check connections
mysql -u root -ppassword -e "SHOW PROCESSLIST;"
```

### MySQL Logs

```bash
# macOS
tail -f /usr/local/var/mysql/*.err

# Linux
tail -f /var/log/mysql/error.log
```

---

## Rollback

Deployments are versioned with timestamps. To rollback:

### List Releases

```bash
# Show all releases (newest first)
ls -lt /opt/shopizer/releases/

# Show current release
ls -l /opt/shopizer/current
```

### Rollback to Previous Release

```bash
# Update symlink to previous release
ln -sfn /opt/shopizer/releases/<old-timestamp> /opt/shopizer/current

# Restart service (macOS)
launchctl unload ~/Library/LaunchAgents/com.shopizer.app.plist
launchctl load ~/Library/LaunchAgents/com.shopizer.app.plist

# Restart service (Linux)
sudo systemctl restart shopizer
```

### Clean Old Releases

```bash
# Keep only last 5 releases (automatic during deployment)
cd /opt/shopizer/releases
ls -t | tail -n +6 | xargs rm -rf
```

---

## Troubleshooting

### Ansible Installation Issues

**Problem:** `ansible: command not found`

**Solution:**
```bash
brew install ansible
```

### Colima Issues

**Problem:** Colima won't start

**Solution:**
```bash
# Check if another VM is running
colima status

# Delete and recreate
colima delete
colima start --cpu 4 --memory 8 --disk 50
```

**Problem:** Docker commands fail

**Solution:**
```bash
# Ensure Docker context is set to Colima
docker context use colima

# Restart Colima
./infra/scripts/colima.sh restart
```

### MySQL Issues

**Problem:** Can't connect to MySQL

**Solution:**
```bash
# Check if MySQL is running
brew services list | grep mysql

# Restart MySQL
brew services restart mysql

# Test connection
mysql -u root -ppassword -e "SHOW DATABASES;"
```

**Problem:** Access denied for user 'root'

**Solution:**
```bash
# Reset MySQL root password
mysql -u root -e "ALTER USER 'root'@'localhost' IDENTIFIED BY 'password';"
```

### Application Issues

**Problem:** Application won't start

**Solution:**
```bash
# Check logs
tail -f /opt/shopizer/shared/logs/shopizer.log

# Check if port 8080 is in use
lsof -i :8080

# Kill process on port 8080
kill -9 $(lsof -ti:8080)

# Restart application (macOS)
launchctl unload ~/Library/LaunchAgents/com.shopizer.app.plist
launchctl load ~/Library/LaunchAgents/com.shopizer.app.plist
```

**Problem:** Database connection errors

**Solution:**
```bash
# Verify database exists
mysql -u root -ppassword -e "SHOW DATABASES LIKE 'SALESMANAGER';"

# Check database.properties
cat /opt/shopizer/shared/database.properties

# Recreate database
mysql -u root -ppassword -e "DROP DATABASE IF EXISTS SALESMANAGER; CREATE DATABASE SALESMANAGER;"
```

### Deployment Issues

**Problem:** JAR file not found

**Solution:**
```bash
# Build the application
cd /path/to/shopizer
./mvnw clean install -DskipTests

# Verify JAR exists
ls -lh sm-shop/target/shopizer.jar
```

**Problem:** Permission denied

**Solution:**
```bash
# Fix ownership
sudo chown -R $(whoami):staff /opt/shopizer

# Fix permissions
chmod +x infra/scripts/*.sh
```

### Reset Everything

If you need to start fresh:

```bash
# Stop all services
launchctl unload ~/Library/LaunchAgents/com.shopizer.app.plist
brew services stop mysql

# Remove application
sudo rm -rf /opt/shopizer

# Drop database
mysql -u root -ppassword -e "DROP DATABASE IF EXISTS SALESMANAGER;"

# Re-provision
./infra/scripts/provision.sh
```

### Get Help

1. Check logs first (`/opt/shopizer/shared/logs/`)
2. Verify prerequisites are installed
3. Ensure ports 3306 and 8080 are available
4. Review Ansible output for errors
5. Check system resources (CPU, memory, disk)

---

## Additional Resources

- [Ansible Documentation](https://docs.ansible.com/)
- [Colima Documentation](https://github.com/abiosoft/colima)
- [Shopizer Documentation](https://shopizer-ecommerce.github.io/documentation/)
- [MySQL Documentation](https://dev.mysql.com/doc/)

---

## Summary

You now have complete infrastructure as code for Shopizer:

✅ Automated provisioning with Ansible  
✅ One-command deployment  
✅ Service management (systemd/LaunchDaemon)  
✅ Versioned releases with rollback  
✅ CI/CD integration ready  
✅ Production-ready setup  
✅ Comprehensive monitoring  

**Next Steps:**
1. Run provisioning: `./infra/scripts/provision.sh`
2. Deploy application: `./infra/scripts/deploy.sh --local`
3. Verify: `curl http://localhost:8080/actuator/health`
4. Commit and push to GitHub
