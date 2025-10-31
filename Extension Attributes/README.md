# Intune Device Extension Attributes Manager

This folder contains tools for managing and visualizing extension attributes for Intune-managed Windows devices.

## Overview

Extension attributes in Intune allow you to store up to 15 custom text values (extensionAttribute1 through extensionAttribute15) on each managed device. These attributes can be used for:
- Custom categorization and tagging
- Storing business-specific metadata
- Integration with other systems
- Custom reporting and filtering

## Tools Included

### 1. PowerShell GUI Tool (Recommended for Read/Write Operations)

**File:** `Manage-IntuneDeviceExtensionAttributes.ps1`

A full-featured Windows Forms GUI application that provides complete management of device extension attributes.

#### Features

- **Interactive Authentication:** Secure authentication using Microsoft Authentication Library (MSAL)
- **Device Search:** Search for devices by name with auto-complete
- **Device Selection:** Handle multiple search results with selection dialog
- **View Extension Attributes:** Display all 15 extension attributes for selected device
- **Modify Attributes:** Add, edit, or remove extension attributes
- **Clear All:** Bulk clear all extension attributes
- **Save Changes:** Persist changes back to Intune via Microsoft Graph API
- **Status Indicators:** Visual feedback on device attribute status

#### Prerequisites

- Windows PowerShell 5.1 or later / PowerShell Core 7+
- MSAL.PS module (version 4.37.0.0 or later)
- Appropriate Microsoft Graph API permissions:
  - `DeviceManagementManagedDevices.Read.All`
  - `DeviceManagementManagedDevices.ReadWrite.All`

#### Installation

1. Install the MSAL.PS module:
   ```powershell
   Install-Module -Name MSAL.PS -MinimumVersion 4.37.0.0 -Scope CurrentUser
   ```

2. Ensure you have the necessary permissions in Azure AD

#### Usage

##### Basic Usage

```powershell
# Launch the GUI
.\Manage-IntuneDeviceExtensionAttributes.ps1
```

##### With Tenant ID

```powershell
# Launch with specific tenant ID
.\Manage-IntuneDeviceExtensionAttributes.ps1 -TenantId "xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx"
```

##### With Verbose Logging

```powershell
# Enable verbose output
.\Manage-IntuneDeviceExtensionAttributes.ps1 -Verbose
```

#### Step-by-Step Guide

1. **Launch the application**
   ```powershell
   .\Manage-IntuneDeviceExtensionAttributes.ps1
   ```

2. **Authenticate**
   - Click the "Authenticate" button
   - Sign in with your Azure AD credentials
   - Grant consent if prompted

3. **Search for a Device**
   - Enter the device name (or partial name) in the search box
   - Click "Search" or press Enter
   - If multiple devices match, select one from the list

4. **View Extension Attributes**
   - Device information appears in the "Device Information" section
   - Extension attributes are displayed in text boxes
   - Empty attributes are shown as blank
   - Status bar indicates if the device has any extension attributes set

5. **Modify Extension Attributes**
   - Type or edit values in any of the 15 extension attribute boxes
   - Leave blank to clear an attribute (will be set to null on save)
   - Changes are not saved until you click "Save"

6. **Clear All Attributes (Optional)**
   - Click "Clear All" to empty all extension attribute fields
   - This doesn't save immediately - you must still click "Save"

7. **Save Changes**
   - Click the "Save" button
   - Confirm the save operation
   - Wait for the success message

#### Permissions Required

The script requires the following Microsoft Graph API permissions:

| Permission | Type | Description |
|------------|------|-------------|
| `DeviceManagementManagedDevices.Read.All` | Application or Delegated | Read Intune managed devices |
| `DeviceManagementManagedDevices.ReadWrite.All` | Application or Delegated | Read and write Intune managed devices |

**Note:** The script uses delegated permissions through interactive authentication. Ensure your user account has been granted these permissions in Azure AD.

#### Troubleshooting

**Issue: Authentication fails**
- Ensure MSAL.PS module is installed: `Get-Module -ListAvailable MSAL.PS`
- Check that your account has permissions
- Try specifying the TenantId parameter

**Issue: Device not found**
- Verify the device is enrolled in Intune
- Check that it's a Windows device
- Ensure the device name is correct (case-insensitive)

**Issue: Save fails**
- Verify you have `DeviceManagementManagedDevices.ReadWrite.All` permission
- Check that your access token hasn't expired (re-authenticate if needed)
- Ensure the device ID is valid

**Issue: Module not found error**
```powershell
# Install MSAL.PS module
Install-Module -Name MSAL.PS -Scope CurrentUser -Force

# Verify installation
Get-Module -ListAvailable MSAL.PS
```

---

### 2. Azure Workbook (Read-Only Visualization)

**File:** `IntuneDeviceExtensionAttributes-Workbook.json`

An Azure Workbook template for visualizing extension attributes in Azure Monitor. This provides read-only views and reporting.

#### Features

- **Device Overview:** Searchable list of Windows devices
- **Extension Attribute Status:** Visual indicators for devices with/without attributes
- **Detailed View:** Click a device to see all extension attributes
- **Filtering:** Filter by device name or attribute status
- **Statistics:** Charts showing extension attribute usage across all devices
- **Usage Counts:** Bar chart showing which attributes are most used

#### Prerequisites

- Azure subscription
- Intune devices synced to Log Analytics workspace
- Azure Monitor Workbooks access

#### Installation

1. **Ensure Intune Data is Flowing to Log Analytics**

   You need to configure Intune to send device data to a Log Analytics workspace:

   a. In Azure Portal, navigate to **Microsoft Intune** > **Devices** > **Monitor** > **Diagnostic settings**

   b. Add a diagnostic setting:
      - Name: `IntuneDeviceLogs`
      - Categories: Select **DeviceComplianceOrg** and **Devices**
      - Destination: **Send to Log Analytics workspace**
      - Select your Log Analytics workspace

   c. Wait 15-30 minutes for data to start flowing

2. **Import the Workbook**

   a. In Azure Portal, navigate to **Azure Monitor** > **Workbooks**

   b. Click **+ New**

   c. Click the **Advanced Editor** button (code icon)

   d. Replace the default JSON with the contents of `IntuneDeviceExtensionAttributes-Workbook.json`

   e. Click **Apply**

   f. Click **Done Editing**

   g. Click **Save** and provide:
      - Title: `Intune Device Extension Attributes`
      - Subscription: Select your subscription
      - Resource group: Select or create a resource group
      - Location: Select a location

   h. Click **Apply**

3. **Configure the Workbook**

   After importing, you may need to:
   - Select the correct Log Analytics workspace
   - Adjust the time range
   - Verify that the `IntuneDevices` table exists in your workspace

#### Usage

1. **Open the Workbook**
   - Navigate to Azure Monitor > Workbooks
   - Find "Intune Device Extension Attributes"
   - Click to open

2. **Filter Devices**
   - Use the "Device Name" filter to search for specific devices
   - Use the "Filter by Extension Attributes" dropdown to show:
     - All Devices
     - Only devices with extension attributes
     - Only devices without extension attributes

3. **View Device Details**
   - Click on a device in the table
   - The "Extension Attributes Detail" section below shows all 15 attributes
   - Green checkmark = attribute is set
   - Gray = attribute is not set

4. **Review Statistics**
   - The "Statistics" section shows:
     - Total devices
     - Devices with/without extension attributes
     - Percentage with extension attributes
   - Bar chart shows usage count per attribute

#### Limitations

- **Read-Only:** The Azure Workbook cannot modify extension attributes
- **Data Latency:** Log Analytics data may have 5-30 minute delay
- **Requires Log Analytics:** Intune devices must be configured to send logs to a Log Analytics workspace

#### Customization

You can customize the workbook:

1. Open the workbook
2. Click "Edit"
3. Modify queries, add visualizations, or change filters
4. Save your changes

**Example Custom Query:**
```kusto
IntuneDevices
| where DeviceType == "Windows"
| where isnotempty(ExtensionAttribute1)
| summarize Count = count() by ExtensionAttribute1
| order by Count desc
```

---

## Comparison: PowerShell GUI vs. Azure Workbook

| Feature | PowerShell GUI | Azure Workbook |
|---------|---------------|----------------|
| **Read Devices** | Yes | Yes |
| **Search Devices** | Yes | Yes |
| **View Extension Attributes** | Yes | Yes |
| **Modify Extension Attributes** | Yes | No |
| **Real-time Data** | Yes | No (5-30 min delay) |
| **Visualizations** | No | Yes (charts, graphs) |
| **Statistics** | No | Yes |
| **Prerequisites** | MSAL.PS module | Log Analytics workspace |
| **Platform** | Windows (PowerShell) | Web-based (any browser) |
| **Best For** | Making changes | Reporting & analytics |

## Extension Attributes Schema

Each Intune managed device supports 15 extension attributes:

| Attribute Name | Type | Max Length | Description |
|----------------|------|------------|-------------|
| extensionAttribute1 | String | 256 chars | Custom attribute 1 |
| extensionAttribute2 | String | 256 chars | Custom attribute 2 |
| extensionAttribute3 | String | 256 chars | Custom attribute 3 |
| extensionAttribute4 | String | 256 chars | Custom attribute 4 |
| extensionAttribute5 | String | 256 chars | Custom attribute 5 |
| extensionAttribute6 | String | 256 chars | Custom attribute 6 |
| extensionAttribute7 | String | 256 chars | Custom attribute 7 |
| extensionAttribute8 | String | 256 chars | Custom attribute 8 |
| extensionAttribute9 | String | 256 chars | Custom attribute 9 |
| extensionAttribute10 | String | 256 chars | Custom attribute 10 |
| extensionAttribute11 | String | 256 chars | Custom attribute 11 |
| extensionAttribute12 | String | 256 chars | Custom attribute 12 |
| extensionAttribute13 | String | 256 chars | Custom attribute 13 |
| extensionAttribute14 | String | 256 chars | Custom attribute 14 |
| extensionAttribute15 | String | 256 chars | Custom attribute 15 |

## Use Cases

### Example 1: Department Tagging
Use `extensionAttribute1` for department names:
- IT Department
- Finance
- HR
- Sales

### Example 2: Project Assignment
Use `extensionAttribute2` for project codes:
- PROJ-2024-001
- PROJ-2024-002

### Example 3: Cost Center
Use `extensionAttribute3` for cost center tracking:
- CC-100-IT
- CC-200-SALES

### Example 4: Asset ID
Use `extensionAttribute4` for internal asset tracking:
- ASSET-12345
- ASSET-67890

### Example 5: Custom Compliance Tags
Use `extensionAttribute5` for compliance status:
- PCI-COMPLIANT
- HIPAA-REQUIRED
- SOC2-CERTIFIED

## API Reference

The PowerShell script uses the Microsoft Graph API beta endpoint:

### Read Devices
```http
GET https://graph.microsoft.com/beta/deviceManagement/managedDevices?$filter=deviceName eq 'DEVICE-NAME'&$select=id,deviceName,extensionAttribute1,extensionAttribute2,...,extensionAttribute15
```

### Update Extension Attributes
```http
PATCH https://graph.microsoft.com/beta/deviceManagement/managedDevices('{device-id}')
Content-Type: application/json

{
  "extensionAttribute1": "value1",
  "extensionAttribute2": "value2",
  ...
}
```

## Security Considerations

1. **Sensitive Data:** Extension attributes are stored in plain text. Do not store passwords, secrets, or PII.

2. **Access Control:** Limit who can run the PowerShell script by controlling Azure AD role assignments.

3. **Audit Logging:** All changes are logged in Azure AD audit logs. Review regularly.

4. **Least Privilege:** Grant only the necessary Graph API permissions.

5. **Token Expiration:** Access tokens expire after 1 hour. The script prompts for re-authentication when needed.

## Limitations

1. **Character Limit:** Each extension attribute is limited to 256 characters.

2. **Device Support:** Extension attributes are only supported on managed devices (not Azure AD joined only).

3. **Graph API Version:** Extension attributes require the beta endpoint (not available in v1.0).

4. **Update Frequency:** Changes may take 5-10 minutes to sync across all Intune services.

5. **Bulk Operations:** The GUI tool operates on one device at a time. For bulk operations, consider creating a custom script.

## Automation Examples

### Bulk Set Extension Attribute via PowerShell

```powershell
# Install MSAL.PS
Install-Module -Name MSAL.PS -Scope CurrentUser

# Authenticate
$ClientId = "d1ddf0e4-d672-4dae-b554-9d5bdfd93547"
$Token = Get-MsalToken -ClientId $ClientId -Scopes "https://graph.microsoft.com/.default" -Interactive

# Get all Windows devices
$Uri = "https://graph.microsoft.com/beta/deviceManagement/managedDevices?`$filter=operatingSystem eq 'Windows'"
$Headers = @{ Authorization = "Bearer $($Token.AccessToken)" }
$Devices = (Invoke-RestMethod -Uri $Uri -Headers $Headers -Method GET).value

# Set extensionAttribute1 to "Department-IT" for all devices
foreach ($Device in $Devices) {
    $UpdateUri = "https://graph.microsoft.com/beta/deviceManagement/managedDevices('$($Device.id)')"
    $Body = @{ extensionAttribute1 = "Department-IT" } | ConvertTo-Json

    Invoke-RestMethod -Uri $UpdateUri -Headers $Headers -Method PATCH -Body $Body -ContentType "application/json"
    Write-Host "Updated device: $($Device.deviceName)"
}
```

### Query Devices by Extension Attribute

```powershell
# Get devices where extensionAttribute1 contains "Finance"
$Uri = "https://graph.microsoft.com/beta/deviceManagement/managedDevices?`$filter=contains(extensionAttribute1,'Finance')"
$Headers = @{ Authorization = "Bearer $($Token.AccessToken)" }
$FinanceDevices = (Invoke-RestMethod -Uri $Uri -Headers $Headers -Method GET).value

$FinanceDevices | Select-Object deviceName, extensionAttribute1, extensionAttribute2
```

## Support and Contributions

For issues, questions, or contributions:
- Repository: [SCConfigMgr/Intune](https://github.com/SCConfigMgr/Intune)
- Contact: @SCConfigMgr

## Version History

| Version | Date | Changes |
|---------|------|---------|
| 1.0.0 | 2025-10-31 | Initial release with PowerShell GUI and Azure Workbook |

## License

This project follows the same license as the parent SCConfigMgr Intune repository.

---

## Quick Start

**Want to manage extension attributes right now?**

1. Install MSAL.PS:
   ```powershell
   Install-Module -Name MSAL.PS -Scope CurrentUser
   ```

2. Run the GUI:
   ```powershell
   .\Manage-IntuneDeviceExtensionAttributes.ps1
   ```

3. Click "Authenticate" and sign in

4. Search for a device and start managing attributes!

**Questions?** See the troubleshooting section above or create an issue in the repository.
