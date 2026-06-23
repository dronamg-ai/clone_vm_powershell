# clone_vm.ps1 - Clone an existing VM on a standalone ESXi host using PowerCLI
#
# Requirements:
#   Install-Module -Name VMware.PowerCLI -Scope CurrentUser
#
# Usage:
#   .\clone_vm.ps1

# ---------------------------------------------------------------------------
# Configuration - edit these values
# ---------------------------------------------------------------------------
$ESXiHost = "192.168.1.10"          # ESXi IP or hostname
$ESXiUser = "root"
$ESXiPassword = "your-esxi-password"

$SourceVMName = "WinServer2022-Template" # VM to clone from
$SnapshotName = $null                    # Set to snapshot name, or $null for current state

$NewVMName = "win-server-01"          # Name for the new VM
$DatastoreName = "datastore1"             # Target datastore
$NetworkName = "VM Network"             # Port group / network name

$NumCPUs = 2
$MemoryMB = 4096                     # RAM in MB  <- change this for memory
$DiskGB = $null                    # Set to resize disk e.g. 80, or $null to keep source size
# ---------------------------------------------------------------------------


# Suppress certificate warnings for self-signed ESXi certs
Set-PowerCLIConfiguration -InvalidCertificateAction Ignore -Confirm:$false | Out-Null

# Connect to ESXi
Write-Host "[*] Connecting to ESXi host: $ESXiHost ..."
Connect-VIServer -Server $ESXiHost -User $ESXiUser -Password $ESXiPassword | Out-Null
Write-Host "[+] Connected."

try {
    # Look up the source VM
    $SourceVM = Get-VM -Name $SourceVMName -ErrorAction Stop
    Write-Host "[+] Found source VM: $($SourceVM.Name)"

    # Look up datastore and network
    $Datastore = Get-Datastore -Name $DatastoreName -ErrorAction Stop
    Write-Host "[+] Found datastore: $($Datastore.Name)"

    # Build the New-VM parameters
    $CloneParams = @{
        Name        = $NewVMName
        VM          = $SourceVM
        Datastore   = $Datastore
        VMHost      = Get-VMHost
        ErrorAction = "Stop"
    }

    # Clone from a specific snapshot if set
    if ($SnapshotName) {
        $Snapshot = Get-Snapshot -VM $SourceVM -Name $SnapshotName -ErrorAction Stop
        Write-Host "[+] Cloning from snapshot: $($Snapshot.Name)"
        $CloneParams["LinkedClone"] = $false
        $CloneParams["ReferenceSnapshot"] = $Snapshot
    }

    # Clone the VM
    Write-Host "[*] Cloning '$SourceVMName' -> '$NewVMName' ..."
    $NewVM = New-VM @CloneParams
    Write-Host "[+] Clone created: $($NewVM.Name)"

    # Apply CPU and memory settings
    Write-Host "[*] Applying CPU ($NumCPUs vCPU) and memory ($MemoryMB MB) ..."
    $NewVM | Set-VM -NumCpu $NumCPUs -MemoryMB $MemoryMB -Confirm:$false | Out-Null

    # Resize disk if requested
    if ($DiskGB) {
        $Disk = Get-HardDisk -VM $NewVM | Select-Object -First 1
        if ($Disk.CapacityGB -lt $DiskGB) {
            Write-Host "[*] Resizing disk to $DiskGB GB ..."
            $Disk | Set-HardDisk -CapacityGB $DiskGB -Confirm:$false | Out-Null
        }
        else {
            Write-Host "[!] Requested disk size ($DiskGB GB) is not larger than source ($($Disk.CapacityGB) GB). Skipping resize."
        }
    }

    # Attach to network
    Write-Host "[*] Attaching network adapter to '$NetworkName' ..."
    $Network = Get-VirtualNetwork -Name $NetworkName
    Get-NetworkAdapter -VM $NewVM | Set-NetworkAdapter -NetworkName $Network.Name -Confirm:$false | Out-Null

    # Power on the VM
    Write-Host "[*] Powering on '$NewVMName' ..."
    Start-VM -VM $NewVM -Confirm:$false | Out-Null

    # Summary
    $NewVM = Get-VM -Name $NewVMName
    Write-Host ""
    Write-Host "=== Clone complete ==="
    Write-Host "  Name   : $($NewVM.Name)"
    Write-Host "  CPUs   : $($NewVM.NumCpu)"
    Write-Host "  Memory : $($NewVM.MemoryMB) MB"
    Write-Host "  Power  : $($NewVM.PowerState)"

}
catch {
    Write-Host "[-] Error: $_"
}
finally {
    Disconnect-VIServer -Server $ESXiHost -Confirm:$false
    Write-Host "[+] Disconnected from ESXi."
}