# ESXi VM Cloning Script (PowerCLI)

A PowerShell script to easily clone an existing Virtual Machine (VM) on a standalone VMware ESXi host using the VMware PowerCLI module.

## Features

- **Automated VM Cloning**: Clones a source VM/template to a new VM on a specified datastore.
- **Linked or Full Clones**: Option to clone from a specific snapshot.
- **Resource Customization**: Customize CPU cores and Memory allocation.
- **Storage & Networking**: Customize virtual network port group attachment and resize virtual disks.
- **Auto Power-On**: Powers on the newly cloned virtual machine.

## Prerequisites

1. **PowerShell 5.1+ or PowerShell Core**
2. **VMware PowerCLI Module**:
   Install it by running the following command in an administrative PowerShell terminal:
   ```powershell
   Install-Module -Name VMware.PowerCLI -Scope CurrentUser
   ```

## Configuration

Open [clone_vm.ps1](clone_vm.ps1) and update the configuration variables at the top of the file:

```powershell
# ESXi Host details
$ESXiHost = "192.168.1.10"
$ESXiUser = "root"
$ESXiPassword = "your-esxi-password" # Keep this secure!

# Virtual Machine details
$SourceVMName = "WinServer2022-Template"
$SnapshotName = $null                    # Set to snapshot name, or $null for current state

# Target settings
$NewVMName = "win-server-01"
$DatastoreName = "datastore1"
$NetworkName = "VM Network"

# Hardware resources
$NumCPUs = 2
$MemoryMB = 4096                         # RAM in MB
$DiskGB = $null                          # Set to resize disk e.g. 80, or $null to keep source size
```

> [!WARNING]
> Do not commit passwords or sensitive credentials to version control. If you intend to share this script, consider removing your ESXi password or utilizing environment variables / secure credential storage.

## Usage

1. Open PowerShell.
2. Navigate to the script directory:
   ```powershell
   cd c:\scripts\esxi\powershell
   ```
3. Run the script:
   ```powershell
   .\clone_vm.ps1
   ```

## Troubleshooting

- **Certificate Warnings**: The script is configured to automatically ignore self-signed certificate warnings from ESXi hosts using:
  ```powershell
  Set-PowerCLIConfiguration -InvalidCertificateAction Ignore
  ```
- **Execution Policy**: If you get a policy error when running scripts, run:
  ```powershell
  Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope Process
  ```
