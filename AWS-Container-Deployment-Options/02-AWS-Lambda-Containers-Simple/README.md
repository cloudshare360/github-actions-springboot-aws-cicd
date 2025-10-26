# 02-AWS-Lambda-Containers-Simple 🔥

## Complexity Level: 🟢 **Simple** (Minimal configuration)

## Overview
Deploy containerized Spring Boot applications as serverless functions with AWS Lambda. Perfect for event-driven workloads.

## 🔥 Why Choose Lambda Containers?
- ✅ **Simplest serverless** - Minimal infrastructure management
- ✅ **Pay-per-invoke** - Extremely cost-effective for low traffic
- ✅ **Auto-scaling** - Instant scaling from zero
- ✅ **Quick setup** - 1-2 hours to deploy
- ✅ **Event-driven** - Perfect for triggers and webhooks

## 📋 What's Included
This folder will contain:
- Lambda-compatible Dockerfiles
- Function deployment scripts
- Event source configurations
- API Gateway integration
- Cold start optimization
- Memory and timeout tuning

## 🚀 Use Cases
- **API Endpoints**: Lightweight REST APIs
- **Event Processing**: S3, DynamoDB triggers
- **Webhooks**: GitHub, Slack integrations
- **Microservices**: Small, focused services
- **Scheduled Functions**: Cron-like operations

## ⚠️ Limitations
- **15-minute timeout** maximum
- **10GB memory** maximum
- **Cold starts** - Initial latency
- **Stateless** - No persistent storage

## 💰 Cost Estimate
- **Free Tier**: 1M requests + 400,000 GB-seconds/month
- **Beyond Free**: $0.20 per 1M requests + compute time
- **Typical**: $1-10/month for moderate usage

## 🔗 Integration
Perfect with:
- API Gateway
- CloudWatch Events
- S3 Event Notifications
- DynamoDB Streams
- SQS/SNS