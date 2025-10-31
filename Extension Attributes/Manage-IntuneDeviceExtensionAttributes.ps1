<#
.SYNOPSIS
    GUI tool for managing Intune device extension attributes.

.DESCRIPTION
    This script provides a Windows Forms GUI for searching Intune devices and managing their extension attributes.
    It allows you to search for devices by name, view current extension attributes, and add/modify/remove them.

.PARAMETER TenantId
    Specify the tenant ID (optional). If not provided, will prompt during authentication.

.EXAMPLE
    .\Manage-IntuneDeviceExtensionAttributes.ps1

    Launch the GUI tool for managing device extension attributes.

.NOTES
    FileName:    Manage-IntuneDeviceExtensionAttributes.ps1
    Author:      SCConfigMgr
    Contact:     @SCConfigMgr
    Created:     2025-10-31
    Updated:     2025-10-31

    Version history:
    1.0.0 - (2025-10-31) Script created
#>

[CmdletBinding(SupportsShouldProcess = $true)]
param(
    [parameter(Mandatory = $false, HelpMessage = "Specify the tenant ID.")]
    [ValidateNotNullOrEmpty()]
    [string]$TenantId
)

Begin {
    # Requires
    #Requires -Version 5.1
    #Requires -Modules @{ ModuleName="MSAL.PS"; ModuleVersion="4.37.0.0" }
}

Process {
    # Functions
    function Get-MsalToken {
        <#
        .SYNOPSIS
            Acquire an access token for Microsoft Graph API.
        #>
        param(
            [parameter(Mandatory = $false)]
            [string]$TenantId
        )

        try {
            # Define parameters for token acquisition
            $ClientId = "d1ddf0e4-d672-4dae-b554-9d5bdfd93547" # Microsoft Intune PowerShell
            $RedirectUri = "urn:ietf:wg:oauth:2.0:oob"

            # Build token request parameters
            $TokenParams = @{
                ClientId = $ClientId
                RedirectUri = $RedirectUri
                Scopes = @("https://graph.microsoft.com/.default")
            }

            if ($PSBoundParameters.ContainsKey("TenantId")) {
                $TokenParams.Add("TenantId", $TenantId)
            }

            # Acquire token
            Write-Verbose -Message "Acquiring access token for Microsoft Graph API"
            $AuthToken = Get-MsalToken @TokenParams -Interactive -ErrorAction Stop

            if ($AuthToken) {
                Write-Verbose -Message "Successfully acquired access token"
                return $AuthToken
            }
        }
        catch [System.Exception] {
            Write-Warning -Message "An error occurred while acquiring access token. Error message: $($_.Exception.Message)"
            throw
        }
    }

    function Invoke-GraphAPIRequest {
        <#
        .SYNOPSIS
            Invoke a Microsoft Graph API request.
        #>
        param(
            [parameter(Mandatory = $true)]
            [ValidateNotNullOrEmpty()]
            [string]$Uri,

            [parameter(Mandatory = $true)]
            [ValidateNotNullOrEmpty()]
            [string]$AccessToken,

            [parameter(Mandatory = $false)]
            [ValidateSet("GET", "POST", "PATCH", "DELETE", "PUT")]
            [string]$Method = "GET",

            [parameter(Mandatory = $false)]
            [ValidateNotNullOrEmpty()]
            [object]$Body,

            [parameter(Mandatory = $false)]
            [ValidateNotNullOrEmpty()]
            [string]$ContentType = "application/json"
        )

        try {
            # Construct header with access token
            $Headers = @{
                "Authorization" = "Bearer $AccessToken"
                "Content-Type" = $ContentType
            }

            # Build request parameters
            $RequestParams = @{
                Uri = $Uri
                Headers = $Headers
                Method = $Method
                ErrorAction = "Stop"
            }

            if ($PSBoundParameters.ContainsKey("Body")) {
                if ($Body -is [string]) {
                    $RequestParams.Add("Body", $Body)
                }
                else {
                    $RequestParams.Add("Body", ($Body | ConvertTo-Json -Depth 10))
                }
            }

            # Invoke request
            Write-Verbose -Message "Invoking Graph API request: $Method $Uri"
            $Response = Invoke-RestMethod @RequestParams

            # Handle pagination
            if ($Response.'@odata.nextLink') {
                $Results = @($Response.value)
                $NextLink = $Response.'@odata.nextLink'

                while ($NextLink) {
                    $Response = Invoke-RestMethod -Uri $NextLink -Headers $Headers -Method Get -ErrorAction Stop
                    $Results += $Response.value
                    $NextLink = $Response.'@odata.nextLink'
                }

                return $Results
            }
            elseif ($Response.value) {
                return $Response.value
            }
            else {
                return $Response
            }
        }
        catch [System.Exception] {
            Write-Warning -Message "Failed to invoke Graph API request. Error message: $($_.Exception.Message)"
            throw
        }
    }

    function Get-IntuneDevices {
        <#
        .SYNOPSIS
            Get Intune managed devices with extension attributes.
        #>
        param(
            [parameter(Mandatory = $true)]
            [string]$AccessToken,

            [parameter(Mandatory = $false)]
            [string]$SearchQuery
        )

        try {
            $GraphVersion = "beta"

            if ($SearchQuery) {
                # Search for specific device
                $Uri = "https://graph.microsoft.com/$GraphVersion/deviceManagement/managedDevices?`$filter=deviceName eq '$SearchQuery' or startswith(deviceName,'$SearchQuery')&`$select=id,deviceName,operatingSystem,osVersion,serialNumber,model,manufacturer,managedDeviceName,azureADDeviceId,extensionAttribute1,extensionAttribute2,extensionAttribute3,extensionAttribute4,extensionAttribute5,extensionAttribute6,extensionAttribute7,extensionAttribute8,extensionAttribute9,extensionAttribute10,extensionAttribute11,extensionAttribute12,extensionAttribute13,extensionAttribute14,extensionAttribute15"
            }
            else {
                # Get all Windows devices
                $Uri = "https://graph.microsoft.com/$GraphVersion/deviceManagement/managedDevices?`$filter=operatingSystem eq 'Windows'&`$select=id,deviceName,operatingSystem,osVersion,serialNumber,model,manufacturer,managedDeviceName,azureADDeviceId,extensionAttribute1,extensionAttribute2,extensionAttribute3,extensionAttribute4,extensionAttribute5,extensionAttribute6,extensionAttribute7,extensionAttribute8,extensionAttribute9,extensionAttribute10,extensionAttribute11,extensionAttribute12,extensionAttribute13,extensionAttribute14,extensionAttribute15"
            }

            $Devices = Invoke-GraphAPIRequest -Uri $Uri -AccessToken $AccessToken -Method GET
            return $Devices
        }
        catch [System.Exception] {
            Write-Warning -Message "Failed to retrieve devices. Error message: $($_.Exception.Message)"
            throw
        }
    }

    function Update-DeviceExtensionAttributes {
        <#
        .SYNOPSIS
            Update extension attributes for an Intune managed device.
        #>
        param(
            [parameter(Mandatory = $true)]
            [string]$AccessToken,

            [parameter(Mandatory = $true)]
            [string]$DeviceId,

            [parameter(Mandatory = $true)]
            [hashtable]$ExtensionAttributes
        )

        try {
            $GraphVersion = "beta"
            $Uri = "https://graph.microsoft.com/$GraphVersion/deviceManagement/managedDevices('$DeviceId')"

            # Build body with only extension attributes
            $Body = @{}
            foreach ($Key in $ExtensionAttributes.Keys) {
                $Body[$Key] = $ExtensionAttributes[$Key]
            }

            Write-Verbose -Message "Updating device $DeviceId with extension attributes"
            $Response = Invoke-GraphAPIRequest -Uri $Uri -AccessToken $AccessToken -Method PATCH -Body $Body

            return $Response
        }
        catch [System.Exception] {
            Write-Warning -Message "Failed to update extension attributes. Error message: $($_.Exception.Message)"
            throw
        }
    }

    # Main GUI
    function Show-ExtensionAttributeGUI {
        Add-Type -AssemblyName System.Windows.Forms
        Add-Type -AssemblyName System.Drawing

        # Create main form
        $Form = New-Object System.Windows.Forms.Form
        $Form.Text = "Intune Device Extension Attribute Manager"
        $Form.Size = New-Object System.Drawing.Size(900, 700)
        $Form.StartPosition = "CenterScreen"
        $Form.FormBorderStyle = "FixedDialog"
        $Form.MaximizeBox = $false

        # Global variables
        $Script:CurrentDevice = $null
        $Script:AccessToken = $null
        $Script:ExtensionTextBoxes = @{}

        # Create status bar
        $StatusBar = New-Object System.Windows.Forms.StatusBar
        $StatusBar.Text = "Not authenticated"
        $Form.Controls.Add($StatusBar)

        # Authentication button
        $BtnAuth = New-Object System.Windows.Forms.Button
        $BtnAuth.Location = New-Object System.Drawing.Point(10, 10)
        $BtnAuth.Size = New-Object System.Drawing.Size(150, 30)
        $BtnAuth.Text = "Authenticate"
        $BtnAuth.Add_Click({
            try {
                $StatusBar.Text = "Authenticating..."
                $Form.Cursor = [System.Windows.Forms.Cursors]::WaitCursor

                $TokenParams = @{}
                if ($TenantId) {
                    $TokenParams.Add("TenantId", $TenantId)
                }

                $Token = Get-MsalToken @TokenParams
                $Script:AccessToken = $Token.AccessToken

                $StatusBar.Text = "Authenticated successfully as $($Token.Account.Username)"
                $BtnSearch.Enabled = $true
                $Form.Cursor = [System.Windows.Forms.Cursors]::Default
            }
            catch {
                $StatusBar.Text = "Authentication failed: $($_.Exception.Message)"
                $Form.Cursor = [System.Windows.Forms.Cursors]::Default
                [System.Windows.Forms.MessageBox]::Show("Authentication failed: $($_.Exception.Message)", "Error", [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Error)
            }
        })
        $Form.Controls.Add($BtnAuth)

        # Search section
        $LblSearch = New-Object System.Windows.Forms.Label
        $LblSearch.Location = New-Object System.Drawing.Point(10, 50)
        $LblSearch.Size = New-Object System.Drawing.Size(100, 20)
        $LblSearch.Text = "Device Name:"
        $Form.Controls.Add($LblSearch)

        $TxtSearch = New-Object System.Windows.Forms.TextBox
        $TxtSearch.Location = New-Object System.Drawing.Point(120, 48)
        $TxtSearch.Size = New-Object System.Drawing.Size(400, 20)
        $Form.Controls.Add($TxtSearch)

        $BtnSearch = New-Object System.Windows.Forms.Button
        $BtnSearch.Location = New-Object System.Drawing.Point(530, 45)
        $BtnSearch.Size = New-Object System.Drawing.Size(100, 25)
        $BtnSearch.Text = "Search"
        $BtnSearch.Enabled = $false
        $BtnSearch.Add_Click({
            try {
                if ([string]::IsNullOrWhiteSpace($TxtSearch.Text)) {
                    [System.Windows.Forms.MessageBox]::Show("Please enter a device name to search.", "Information", [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Information)
                    return
                }

                $StatusBar.Text = "Searching for device..."
                $Form.Cursor = [System.Windows.Forms.Cursors]::WaitCursor

                $Devices = Get-IntuneDevices -AccessToken $Script:AccessToken -SearchQuery $TxtSearch.Text

                $Form.Cursor = [System.Windows.Forms.Cursors]::Default

                if ($Devices.Count -eq 0) {
                    $StatusBar.Text = "No devices found"
                    [System.Windows.Forms.MessageBox]::Show("No devices found matching '$($TxtSearch.Text)'", "Information", [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Information)
                    return
                }
                elseif ($Devices.Count -eq 1) {
                    $Script:CurrentDevice = $Devices
                    Update-DeviceDisplay
                    $StatusBar.Text = "Device loaded: $($Script:CurrentDevice.deviceName)"
                }
                else {
                    # Multiple devices found, show selection dialog
                    $SelectForm = New-Object System.Windows.Forms.Form
                    $SelectForm.Text = "Select Device"
                    $SelectForm.Size = New-Object System.Drawing.Size(600, 400)
                    $SelectForm.StartPosition = "CenterParent"

                    $ListBox = New-Object System.Windows.Forms.ListBox
                    $ListBox.Location = New-Object System.Drawing.Point(10, 10)
                    $ListBox.Size = New-Object System.Drawing.Size(560, 300)

                    foreach ($Device in $Devices) {
                        $ListBox.Items.Add("$($Device.deviceName) - $($Device.manufacturer) $($Device.model) (SN: $($Device.serialNumber))") | Out-Null
                    }

                    $SelectForm.Controls.Add($ListBox)

                    $BtnSelect = New-Object System.Windows.Forms.Button
                    $BtnSelect.Location = New-Object System.Drawing.Point(240, 320)
                    $BtnSelect.Size = New-Object System.Drawing.Size(100, 30)
                    $BtnSelect.Text = "Select"
                    $BtnSelect.DialogResult = [System.Windows.Forms.DialogResult]::OK
                    $SelectForm.Controls.Add($BtnSelect)
                    $SelectForm.AcceptButton = $BtnSelect

                    $Result = $SelectForm.ShowDialog()

                    if ($Result -eq [System.Windows.Forms.DialogResult]::OK -and $ListBox.SelectedIndex -ge 0) {
                        $Script:CurrentDevice = $Devices[$ListBox.SelectedIndex]
                        Update-DeviceDisplay
                        $StatusBar.Text = "Device loaded: $($Script:CurrentDevice.deviceName)"
                    }
                }
            }
            catch {
                $StatusBar.Text = "Search failed: $($_.Exception.Message)"
                $Form.Cursor = [System.Windows.Forms.Cursors]::Default
                [System.Windows.Forms.MessageBox]::Show("Search failed: $($_.Exception.Message)", "Error", [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Error)
            }
        })
        $Form.Controls.Add($BtnSearch)

        # Device information section
        $GrpDevice = New-Object System.Windows.Forms.GroupBox
        $GrpDevice.Location = New-Object System.Drawing.Point(10, 80)
        $GrpDevice.Size = New-Object System.Drawing.Size(860, 100)
        $GrpDevice.Text = "Device Information"
        $Form.Controls.Add($GrpDevice)

        $LblDeviceInfo = New-Object System.Windows.Forms.Label
        $LblDeviceInfo.Location = New-Object System.Drawing.Point(10, 20)
        $LblDeviceInfo.Size = New-Object System.Drawing.Size(840, 70)
        $LblDeviceInfo.Text = "No device selected"
        $LblDeviceInfo.Name = "LblDeviceInfo"
        $GrpDevice.Controls.Add($LblDeviceInfo)

        # Extension Attributes section
        $GrpExtension = New-Object System.Windows.Forms.GroupBox
        $GrpExtension.Location = New-Object System.Drawing.Point(10, 190)
        $GrpExtension.Size = New-Object System.Drawing.Size(860, 420)
        $GrpExtension.Text = "Extension Attributes"
        $Form.Controls.Add($GrpExtension)

        # Create scrollable panel for extension attributes
        $Panel = New-Object System.Windows.Forms.Panel
        $Panel.Location = New-Object System.Drawing.Point(10, 20)
        $Panel.Size = New-Object System.Drawing.Size(840, 350)
        $Panel.AutoScroll = $true
        $GrpExtension.Controls.Add($Panel)

        # Create 15 extension attribute fields
        for ($i = 1; $i -le 15; $i++) {
            $YPos = ($i - 1) * 30

            $Lbl = New-Object System.Windows.Forms.Label
            $Lbl.Location = New-Object System.Drawing.Point(10, $YPos + 5)
            $Lbl.Size = New-Object System.Drawing.Size(150, 20)
            $Lbl.Text = "extensionAttribute$i :"
            $Panel.Controls.Add($Lbl)

            $Txt = New-Object System.Windows.Forms.TextBox
            $Txt.Location = New-Object System.Drawing.Point(170, $YPos)
            $Txt.Size = New-Object System.Drawing.Size(600, 20)
            $Txt.Name = "extensionAttribute$i"
            $Txt.Enabled = $false
            $Panel.Controls.Add($Txt)

            $Script:ExtensionTextBoxes["extensionAttribute$i"] = $Txt
        }

        # Save button
        $BtnSave = New-Object System.Windows.Forms.Button
        $BtnSave.Location = New-Object System.Drawing.Point(380, 380)
        $BtnSave.Size = New-Object System.Drawing.Size(100, 30)
        $BtnSave.Text = "Save"
        $BtnSave.Enabled = $false
        $BtnSave.Name = "BtnSave"
        $BtnSave.Add_Click({
            try {
                if ($null -eq $Script:CurrentDevice) {
                    [System.Windows.Forms.MessageBox]::Show("No device selected.", "Information", [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Information)
                    return
                }

                $Result = [System.Windows.Forms.MessageBox]::Show("Are you sure you want to save the extension attributes for device '$($Script:CurrentDevice.deviceName)'?", "Confirm Save", [System.Windows.Forms.MessageBoxButtons]::YesNo, [System.Windows.Forms.MessageBoxIcon]::Question)

                if ($Result -eq [System.Windows.Forms.DialogResult]::Yes) {
                    $StatusBar.Text = "Saving extension attributes..."
                    $Form.Cursor = [System.Windows.Forms.Cursors]::WaitCursor

                    # Collect extension attributes
                    $ExtAttribs = @{}
                    for ($i = 1; $i -le 15; $i++) {
                        $AttrName = "extensionAttribute$i"
                        $Value = $Script:ExtensionTextBoxes[$AttrName].Text

                        # Include the attribute (Graph API handles null/empty values)
                        if ([string]::IsNullOrWhiteSpace($Value)) {
                            $ExtAttribs[$AttrName] = $null
                        }
                        else {
                            $ExtAttribs[$AttrName] = $Value
                        }
                    }

                    # Update device
                    Update-DeviceExtensionAttributes -AccessToken $Script:AccessToken -DeviceId $Script:CurrentDevice.id -ExtensionAttributes $ExtAttribs

                    $Form.Cursor = [System.Windows.Forms.Cursors]::Default
                    $StatusBar.Text = "Extension attributes saved successfully"
                    [System.Windows.Forms.MessageBox]::Show("Extension attributes saved successfully for device '$($Script:CurrentDevice.deviceName)'.", "Success", [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Information)
                }
            }
            catch {
                $StatusBar.Text = "Save failed: $($_.Exception.Message)"
                $Form.Cursor = [System.Windows.Forms.Cursors]::Default
                [System.Windows.Forms.MessageBox]::Show("Failed to save extension attributes: $($_.Exception.Message)", "Error", [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Error)
            }
        })
        $GrpExtension.Controls.Add($BtnSave)

        # Clear button
        $BtnClear = New-Object System.Windows.Forms.Button
        $BtnClear.Location = New-Object System.Drawing.Point(490, 380)
        $BtnClear.Size = New-Object System.Drawing.Size(100, 30)
        $BtnClear.Text = "Clear All"
        $BtnClear.Enabled = $false
        $BtnClear.Name = "BtnClear"
        $BtnClear.Add_Click({
            $Result = [System.Windows.Forms.MessageBox]::Show("Are you sure you want to clear all extension attributes? This will empty all fields but won't save until you click Save.", "Confirm Clear", [System.Windows.Forms.MessageBoxButtons]::YesNo, [System.Windows.Forms.MessageBoxIcon]::Warning)

            if ($Result -eq [System.Windows.Forms.DialogResult]::Yes) {
                for ($i = 1; $i -le 15; $i++) {
                    $Script:ExtensionTextBoxes["extensionAttribute$i"].Text = ""
                }
                $StatusBar.Text = "All extension attributes cleared (not saved yet)"
            }
        })
        $GrpExtension.Controls.Add($BtnClear)

        # Function to update device display
        function Update-DeviceDisplay {
            if ($null -ne $Script:CurrentDevice) {
                # Update device info
                $InfoText = @"
Device Name: $($Script:CurrentDevice.deviceName)
Manufacturer: $($Script:CurrentDevice.manufacturer)
Model: $($Script:CurrentDevice.model)
Serial Number: $($Script:CurrentDevice.serialNumber)
OS: $($Script:CurrentDevice.operatingSystem) $($Script:CurrentDevice.osVersion)
"@
                $LblDeviceInfo.Text = $InfoText

                # Update extension attributes
                $HasAttributes = $false
                for ($i = 1; $i -le 15; $i++) {
                    $AttrName = "extensionAttribute$i"
                    $Value = $Script:CurrentDevice.$AttrName

                    if ($null -ne $Value -and $Value -ne "") {
                        $Script:ExtensionTextBoxes[$AttrName].Text = $Value
                        $HasAttributes = $true
                    }
                    else {
                        $Script:ExtensionTextBoxes[$AttrName].Text = ""
                    }

                    $Script:ExtensionTextBoxes[$AttrName].Enabled = $true
                }

                # Enable save and clear buttons
                $BtnSave.Enabled = $true
                $BtnClear.Enabled = $true

                if ($HasAttributes) {
                    $StatusBar.Text = "Device has extension attributes"
                }
                else {
                    $StatusBar.Text = "Device has no extension attributes set"
                }
            }
        }

        # Add keyboard shortcut for search (Enter key)
        $TxtSearch.Add_KeyDown({
            param($sender, $e)
            if ($e.KeyCode -eq [System.Windows.Forms.Keys]::Enter) {
                $BtnSearch.PerformClick()
            }
        })

        # Show form
        $Form.Add_Shown({$Form.Activate()})
        [void]$Form.ShowDialog()
    }

    # Start the GUI
    try {
        Write-Verbose -Message "Starting Extension Attribute Manager GUI"
        Show-ExtensionAttributeGUI
    }
    catch [System.Exception] {
        Write-Warning -Message "An error occurred: $($_.Exception.Message)"
        throw
    }
}
