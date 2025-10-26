# 03-AWS-App-Runner-Moderate 🎯

## Complexity Level: 🟡 **Moderate** (Some configuration needed)

## Overview
AWS App Runner is the simplest way to deploy containerized web applications with automatic scaling and minimal configuration.

## 🎯 Why Choose App Runner?
- ✅ **Easiest web deployment** - Minimal configuration required
- ✅ **Automatic scaling** - Scales from zero to handle traffic
- ✅ **Built-in CI/CD** - Direct integration with source code
- ✅ **Quick setup** - 1-3 hours to deploy
- ✅ **Managed platform** - AWS handles all infrastructure

## 📋 What's Included
This folder will contain:
- apprunner.yaml configuration
- Service creation scripts
- Auto-scaling configuration
- Environment variable setup
- Custom domain configuration
- Health check setup

## 🚀 Deployment Strategy
- **Dev Environment**: 0.25 vCPU, 0.5 GB memory
- **QA Environment**: 0.5 vCPU, 1 GB memory
- **Prod Environment**: 1 vCPU, 2 GB memory with auto-scaling

## 💰 Cost Estimate
- **Base Cost**: $5/month per service
- **Compute**: $0.064/hour per vCPU + $0.007/hour per GB
- **Dev**: ~$10-15/month
- **QA**: ~$20-30/month
- **Prod**: ~$50-100/month (depending on traffic)

## 🔗 Integration
Works with:
- Amazon VPC connectors
- AWS X-Ray tracing
- CloudWatch Logs
- AWS Secrets Manager
- Custom domains with Route 53