#!/bin/bash
# GitHub Repository Setup Script
# Run this after creating the repository on GitHub

echo "🚀 Setting up GitHub repository connection..."

# Replace YOUR_USERNAME with your actual GitHub username
GITHUB_USERNAME="cloudshare360"
REPO_NAME="github-actions-springboot-aws-cicd"

echo "📝 Repository: https://github.com/$GITHUB_USERNAME/$REPO_NAME"

# Add remote origin
echo "🔗 Adding remote origin..."
git remote add origin https://github.com/$GITHUB_USERNAME/$REPO_NAME.git

# Verify remote
echo "✅ Verifying remote..."
git remote -v

# Push to GitHub
echo "⬆️ Pushing to GitHub..."
git push -u origin dev

echo "🎉 Repository successfully pushed to GitHub!"
echo "🌐 View your repository at: https://github.com/$GITHUB_USERNAME/$REPO_NAME"