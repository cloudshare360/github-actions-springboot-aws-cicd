# 01-Dockerization-Simple 🐳

## Complexity Level: 🟢 **Simple** (Beginner-friendly)

## Overview
Learn the fundamentals of containerizing Spring Boot applications with Docker. This is the foundation for all container deployment options.

## 🎯 Why Start Here?
- ✅ **Foundation skill** - Required for all other container options
- ✅ **Local development** - Test containers before deploying
- ✅ **Understanding** - Learn how shared Docker images work
- ✅ **Quick learning** - 2-4 hours to master basics
- ✅ **No AWS costs** - Learn locally first

## 🔗 Relationship with Shared Docker Images
This folder focuses on **learning Docker fundamentals**, while `00-Docker-Images-Shared` provides **production-ready configurations** used across deployments:

- **01-Dockerization-Simple**: Educational Docker examples and basic concepts
- **00-Docker-Images-Shared**: Production Docker images used by ECS, EKS, App Runner, etc.

## 📚 Learning Progression
1. **Start here** to understand Docker basics
2. **Reference** `00-Docker-Images-Shared` for production patterns
3. **Apply** learned concepts in deployment folders (02-09)

## 🐳 What's Included
- **Dockerfile Examples**:
  - Basic Dockerfile
  - Multi-stage Dockerfile (Recommended)
  - Production-optimized Dockerfile
  - Lambda-compatible Dockerfile

- **Configuration Files**:
  - .dockerignore
  - docker-compose.yml (local development)
  - docker-compose.override.yml

- **Scripts**:
  - Build scripts
  - Local testing scripts
  - Image optimization tools

## 🏗️ Docker Strategies

### 1. Basic Dockerfile
- Simple, straightforward approach
- Good for learning and development

### 2. Multi-stage Build
- Optimized image size
- Separates build and runtime environments
- **Recommended for production**

### 3. Production Optimized
- Security hardening
- Non-root user
- Health checks
- JVM optimization for containers

## 📊 Image Size Comparison
- **Basic**: ~200-300MB
- **Multi-stage**: ~150-200MB
- **Optimized**: ~120-150MB

## 🔧 Best Practices
- Use specific Java base images
- Implement proper health checks
- Configure JVM for container limits
- Use non-root users for security
- Optimize layer caching
- Include proper logging configuration