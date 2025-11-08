<#
PowerShell script to either:
1) Wipe a disk, create a single partition, rename it, and choose filesystem
2) Just rename an existing volume
#>

# Ask user what they want to do
Write-Host "Select an option:"
Write-Host "1) Wipe and format a disk"
Write-Host "2) Just rename a disk/volume"
$action = Read-Host "Enter 1 or 2"

switch ($action) {
    "1" {
        # List all disks with size in GB
        Get-Disk | ForEach-Object {
            [PSCustomObject]@{
                Number = $_.Number
                FriendlyName = $_.FriendlyName
                SizeGB = [math]::Round($_.Size/1GB, 2)
                PartitionStyle = $_.PartitionStyle
            }
        } | Format-Table -AutoSize

        # Prompt user to select disk number
        $diskNumber = Read-Host "Enter the disk number of the drive to wipe (CAREFUL: all data will be erased!)"

        # Confirm selection
        $confirmation = Read-Host "Are you sure you want to erase Disk $diskNumber? Type YES to continue"
        if ($confirmation -ne "YES") {
            Write-Host "Operation cancelled."
            exit
        }

        # Prompt for new disk name
        $diskName = Read-Host "Enter a new name for the disk (e.g., MYDISK)"

        # Prompt for filesystem choice
        Write-Host "Select the filesystem for the disk:"
        Write-Host "1) FAT32 (compatible with most devices)"
        Write-Host "2) NTFS (supports large files)"
        Write-Host "3) exFAT (good for large files, cross-platform)"
        $fsChoice = Read-Host "Enter 1, 2, or 3"

        switch ($fsChoice) {
            "1" { $fileSystem = "FAT32" }
            "2" { $fileSystem = "NTFS" }
            "3" { $fileSystem = "exFAT" }
            default {
                Write-Host "Invalid choice. Defaulting to FAT32."
                $fileSystem = "FAT32"
            }
        }

        # Get the disk object
        $disk = Get-Disk -Number $diskNumber

        # Clear all partitions
        Write-Host "Wiping all partitions on Disk $diskNumber..."
        $disk | Clear-Disk -RemoveData -Confirm:$false

        # Only initialize if not already initialized
        if ($disk.PartitionStyle -eq 'RAW') {
            Write-Host "Initializing disk..."
            $disk | Initialize-Disk -PartitionStyle MBR
        } else {
            Write-Host "Disk already initialized, skipping initialization."
        }

        # Create a new primary partition using all space
        $partition = New-Partition -DiskNumber $diskNumber -UseMaximumSize -AssignDriveLetter

        # Format with chosen filesystem and label
        Write-Host "Formatting partition as $fileSystem with label '$diskName'..."
        Format-Volume -Partition $partition -FileSystem $fileSystem -NewFileSystemLabel $diskName -Confirm:$false

        Write-Host "Disk has been wiped, formatted as $fileSystem, and renamed to '$diskName' successfully!"
    }

    "2" {
        # List all volumes
        Get-Volume | Format-Table -AutoSize DriveLetter, FileSystem, Size, SizeRemaining, FileSystemLabel

        # Prompt for volume to rename
        $driveLetter = Read-Host "Enter the drive letter of the volume you want to rename (e.g., E)"

        # Prompt for new name
        $newName = Read-Host "Enter the new name for this volume"

        # Rename the volume
        Set-Volume -DriveLetter $driveLetter -NewFileSystemLabel $newName

        Write-Host "Volume $driveLetter has been renamed to '$newName' successfully!"
    }

    default {
        Write-Host "Invalid selection. Exiting."
        exit
    }
}
