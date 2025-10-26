# 00-Spring-Boot-Application-Shared 🍃

## Complexity Level: 🔵 **Foundation** (Shared across all deployments)

## Overview
This folder contains the common Spring Boot application source code that will be used across all AWS deployment options (01-09). This ensures consistency and eliminates code duplication.

## 🎯 Why a Shared Application Folder?
- ✅ **Single source of truth** - One application, multiple deployment strategies
- ✅ **Consistency** - Same codebase across all environments
- ✅ **Maintainability** - Update once, deploy everywhere
- ✅ **Testing** - Test the same code in different deployment scenarios
- ✅ **Comparison** - Easy to compare deployment options with identical code

## 📋 What's Included

### Core Application Structure
```
00-Spring-Boot-Application-Shared/
├── src/
│   ├── main/
│   │   ├── java/com/example/springbootaws/
│   │   │   ├── SpringBootAwsApplication.java    (Main application class)
│   │   │   ├── controller/
│   │   │   │   ├── HealthController.java        (Health check endpoints)
│   │   │   │   ├── ApiController.java           (REST API endpoints)
│   │   │   │   └── InfoController.java          (Application info)
│   │   │   ├── service/
│   │   │   │   ├── UserService.java             (Business logic)
│   │   │   │   └── MetricsService.java          (Custom metrics)
│   │   │   ├── model/
│   │   │   │   ├── User.java                    (Data models)
│   │   │   │   └── ApiResponse.java             (Response wrapper)
│   │   │   ├── config/
│   │   │   │   ├── WebConfig.java               (Web configuration)
│   │   │   │   ├── SecurityConfig.java          (Security setup)
│   │   │   │   └── DatabaseConfig.java          (Database configuration)
│   │   │   └── exception/
│   │   │       ├── GlobalExceptionHandler.java (Error handling)
│   │   │       └── CustomExceptions.java        (Custom exceptions)
│   │   └── resources/
│   │       ├── application.properties           (Default configuration)
│   │       ├── application-dev.properties       (Development config)
│   │       ├── application-qa.properties        (QA config)
│   │       ├── application-prod.properties      (Production config)
│   │       ├── logback-spring.xml              (Logging configuration)
│   │       └── static/                         (Static web content)
│   └── test/
│       └── java/com/example/springbootaws/
│           ├── SpringBootAwsApplicationTests.java
│           ├── controller/
│           ├── service/
│           └── integration/
├── pom.xml                                      (Maven dependencies)
├── .gitignore                                   (Git ignore file)
└── README-APPLICATION.md                        (Application documentation)
```

## 🚀 Application Features

### 1. Health Check Endpoints
- `/actuator/health` - Application health status
- `/actuator/info` - Application information
- `/api/health/detailed` - Custom detailed health check

### 2. REST API Endpoints
- `GET /api/users` - List users
- `GET /api/users/{id}` - Get user by ID
- `POST /api/users` - Create new user
- `PUT /api/users/{id}` - Update user
- `DELETE /api/users/{id}` - Delete user

### 3. Environment-Specific Configuration
- **Development**: H2 in-memory database, debug logging
- **QA**: MySQL database, info-level logging
- **Production**: MySQL/PostgreSQL, warn-level logging, optimized settings

### 4. Monitoring & Observability
- Micrometer metrics integration
- Custom business metrics
- Structured logging with correlation IDs
- Distributed tracing support

### 5. Security Features
- Basic authentication (configurable)
- CORS configuration
- Input validation
- SQL injection prevention

## 🔧 Technologies Used

### Core Dependencies
```xml
<dependencies>
    <!-- Spring Boot Starters -->
    <dependency>
        <groupId>org.springframework.boot</groupId>
        <artifactId>spring-boot-starter-web</artifactId>
    </dependency>
    <dependency>
        <groupId>org.springframework.boot</groupId>
        <artifactId>spring-boot-starter-actuator</artifactId>
    </dependency>
    <dependency>
        <groupId>org.springframework.boot</groupId>
        <artifactId>spring-boot-starter-data-jpa</artifactId>
    </dependency>
    
    <!-- Database -->
    <dependency>
        <groupId>com.h2database</groupId>
        <artifactId>h2</artifactId>
        <scope>runtime</scope>
    </dependency>
    <dependency>
        <groupId>mysql</groupId>
        <artifactId>mysql-connector-java</artifactId>
        <scope>runtime</scope>
    </dependency>
    
    <!-- Monitoring -->
    <dependency>
        <groupId>io.micrometer</groupId>
        <artifactId>micrometer-registry-cloudwatch</artifactId>
    </dependency>
    
    <!-- Testing -->
    <dependency>
        <groupId>org.springframework.boot</groupId>
        <artifactId>spring-boot-starter-test</artifactId>
        <scope>test</scope>
    </dependency>
</dependencies>
```

## 🏗️ Build Instructions

### Local Development
```bash
# Clone/copy the application
cd 00-Spring-Boot-Application-Shared

# Build the application
mvn clean package

# Run locally
mvn spring-boot:run

# Run with specific profile
mvn spring-boot:run -Dspring-boot.run.profiles=dev

# Build JAR for deployment
mvn clean package -DskipTests
```

### Testing
```bash
# Run unit tests
mvn test

# Run integration tests
mvn verify

# Test coverage report
mvn jacoco:report

# Test specific endpoints
curl http://localhost:8080/actuator/health
curl http://localhost:8080/api/users
```

## 🔗 Usage Across Deployment Options

### How Other Folders Use This Application

#### 01-Dockerization-Simple
- Copies the JAR file to create Docker images
- Uses different Dockerfile strategies with the same application

#### 02-AWS-Lambda-Containers-Simple
- Adds Lambda handler wrapper around the application
- Configures for serverless execution

#### 03-AWS-App-Runner-Moderate
- Uses the application with App Runner configuration
- Applies App Runner-specific environment variables

#### 05-Amazon-ECS-Fargate-Intermediate
- Deploys the application in ECS containers
- Configures for multi-environment deployment

#### 08-CI-CD-Pipelines-Integration
- Builds and tests this application in CI/CD pipelines
- Deploys across dev/qa/prod environments

## 📊 Environment Configurations

### Development Environment
```properties
# application-dev.properties
server.port=8080
spring.profiles.active=dev
logging.level.com.example=DEBUG
spring.datasource.url=jdbc:h2:mem:devdb
spring.h2.console.enabled=true
management.endpoints.web.exposure.include=*
```

### QA Environment
```properties
# application-qa.properties
server.port=8080
spring.profiles.active=qa
logging.level.com.example=INFO
spring.datasource.url=jdbc:mysql://qa-db:3306/springbootaws
spring.datasource.username=${DB_USERNAME}
spring.datasource.password=${DB_PASSWORD}
management.endpoints.web.exposure.include=health,info,metrics
```

### Production Environment
```properties
# application-prod.properties
server.port=8080
spring.profiles.active=prod
logging.level.com.example=WARN
spring.datasource.url=jdbc:mysql://prod-db:3306/springbootaws
spring.datasource.username=${DB_USERNAME}
spring.datasource.password=${DB_PASSWORD}
management.endpoints.web.exposure.include=health,info
management.metrics.export.cloudwatch.enabled=true
```

## 🔄 Integration with GitHub Actions

### Multi-Environment Strategy
This application is designed to work seamlessly with your GitHub Actions workflow:

- **dev branch** → Deploys with `application-dev.properties`
- **qa branch** → Deploys with `application-qa.properties`
- **prod branch** → Deploys with `application-prod.properties`
- **master branch** → Release management and hotfixes

### Build Artifacts
- **JAR file**: `target/spring-boot-aws-app-1.0.0.jar`
- **Docker image**: Built from this application
- **Configuration**: Environment-specific property files

## 📈 Performance Optimizations

### JVM Optimizations for Containers
```dockerfile
# JVM settings optimized for container deployment
ENV JAVA_OPTS="-XX:+UseContainerSupport -XX:MaxRAMPercentage=75.0 -XX:+UseG1GC"
```

### Application Optimizations
- Lazy initialization for faster startup
- Connection pooling for database
- Caching for frequently accessed data
- Async processing for non-blocking operations

## 🔒 Security Considerations

### Built-in Security Features
- Input validation on all endpoints
- SQL injection prevention with JPA
- XSS protection with Spring Security
- Environment-specific security configurations

### Secrets Management
- Database passwords from environment variables
- AWS credentials through IAM roles
- Secrets Manager integration for production

## 📋 Next Steps

1. **Copy this application** to start implementing any deployment option
2. **Customize** the business logic for your specific needs
3. **Test locally** before deploying to AWS
4. **Choose a deployment option** from folders 01-09
5. **Follow the deployment guide** in your chosen folder

## 🎯 Best Practices Implemented

- ✅ **12-Factor App** compliance
- ✅ **Environment-specific** configurations
- ✅ **Health checks** for container orchestration
- ✅ **Structured logging** for observability
- ✅ **Metrics collection** for monitoring
- ✅ **Security hardening** best practices
- ✅ **Test coverage** for reliability
- ✅ **Documentation** for maintainability

This shared application serves as the foundation for learning and comparing different AWS deployment strategies while maintaining consistency across all options.