# Intune

Collection of Microsoft Intune management scripts and tools for automation, device management, and configuration.

## Overview

This repository contains PowerShell scripts and tools for managing various aspects of Microsoft Intune, including device management, Autopilot, application deployment, security compliance, and more.

## Features by Category

### Extension Attributes
**New!** Tools for managing and visualizing device extension attributes:
- **PowerShell GUI Tool** - Interactive application for adding/modifying/removing extension attributes
- **Azure Workbook** - Read-only visualization and reporting template
- [Documentation](Extension%20Attributes/README.md)

### Autopilot
Scripts for managing Windows Autopilot devices and deployment.

### Device Management
Tools for querying and managing Intune-enrolled devices.

### Apps
iOS and Android application management scripts.

### Security
BitLocker encryption management and compliance monitoring.

### Configuration
Device configuration profile import/export and management.

### Authentication
Microsoft Graph API authentication helpers and modules.

## Requirements

- Windows PowerShell 5.1 or later / PowerShell Core 7+
- MSAL.PS module for authentication
- Appropriate Microsoft Graph API permissions
- Microsoft Intune subscription

## Getting Started

1. Clone this repository
2. Install required modules:
   ```powershell
   Install-Module -Name MSAL.PS -Scope CurrentUser
   ```
3. Navigate to the script category you need
4. Read the documentation or script help
5. Run with appropriate parameters

## Contributing

Contributions are welcome! Please ensure your scripts follow the existing patterns:
- Clear parameter validation
- Comprehensive help documentation
- Error handling with try-catch blocks
- Verbose logging support
- Graph API best practices

## Support

For issues or questions:
- Create an issue in this repository
- Contact: @SCConfigMgr

## License

See repository license for details.