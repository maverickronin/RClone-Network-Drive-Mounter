# RClone Network Drive Mounter
# Copyright (C) 2025    maverickronin

# This program is free software: you can redistribute it and/or modify
# it under the terms of the GNU Affero General Public License as published
# by the Free Software Foundation, either version 3 of the License, or
# (at your option) any later version.

# This program is distributed in the hope that it will be useful,
# but WITHOUT ANY WARRANTY; without even the implied warranty of
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
# GNU Affero General Public License for more details.

# You should have received a copy of the GNU Affero General Public License
# along with this program.  If not, see <https://www.gnu.org/licenses/>.

#Configuration variables
$DriveLetter = "X"
$ServerDisplayName = "AWS"
$ShareDisplayName = "MyBucket"
$RCloneRemoteName = "AWS-MyBucket"
$RCloneRemotePath = "MyBucket-123"
$RClonePath = "C:\RClone\rclone.exe"
$RCloneConfigFile = "$PWD\rclone.conf"
$EarlyFailWaitTime = 5
$StartupTimeout = 30
$GracefulCloseTimeout = 10
$ConsoleExitTimeout = 10

#Derived variables
$DriveRoot = "\\$ServerDisplayName\$ShareDisplayName"
$WindowTitle = "Log in to the $($DriveLetter):\ Drive"
$RCloneCommand = "`"$RClonePath`" --config `"$RCloneConfigFile`" mount $($RCloneRemoteName):/$RCloneRemotePath $($DriveLetter): --network-mode --vfs-cache-mode full --volname `"$DriveRoot`""
$FullArgument = "/c start `"$WindowTitle`" $RCloneCommand"

Add-Type @'
using System;
using System.Runtime.InteropServices;

public class User32 {

    public enum SW : int {
        Hide            = 0,
        Normal          = 1,
        ShowMinimized   = 2,
        Maximize        = 3,
        ShowNoActivate  = 4,
        Show            = 5,
        Minimize        = 6,
        ShowMinNoActive = 7,
        ShowNA          = 8,
        Restore         = 9,
        Showdefault     = 10,
        Forceminimize   = 11
    }

    [DllImport("user32.dll")]
    public static extern int ShowWindow(IntPtr hwnd, SW nCmdShow);
}
'@

function Get-RClonePID {
    #Returns PID of rclone.exe process with the command line matching the drive letter this script mounts
    (Get-CimInstance Win32_Process -Filter "name = 'rclone.exe'" | Select-Object ProcessId, CommandLine | where{$_.CommandLine -like "*$($RCloneCommand.Replace(" ","*"))*"}).ProcessID
}
function Start-RClone {
    #Start RClone with specified arguments and exit script if it errors if it doesn't seem to start
    #properly

    Start-Process cmd.exe -ArgumentList $FullArgument
    $Script:RClonePID = $null
    Start-Sleep -Seconds $Script:EarlyFailWaitTime

    $i = 0
    while ($true) {
        Start-Sleep -Seconds 1
        $Script:RClonePID = Get-RClonePID
        if ($Script:RClonePID -is [UInt32]) {
            Write-Host "RClone has started"
            break
        }
        if ($i -ge $Script:StartupTimeout - $Script:EarlyFailWaitTime) {
            Write-Host "RClone process not detected"
            Write-Host "Press Enter to exit"
            Read-Host
            Exit 1
        }
        $i++
    }
}

function Stop-RClone {
    #Sends graceful shutdown signal to RClone and checks if it has closed
    #Gives option for forcibly stopping it if it doesn't
    param([switch]$Force)

    if ($Force.IsPresent) {
        & TaskKill.exe /pid $Script:RClonePID /f
    } else {
        & TaskKill.exe /pid $Script:RClonePID
    }

    $i = 0
    while ($true) {
        Start-Sleep -Seconds 1
        $Script:RClonePID = Get-RClonePID
        if ($Script:RClonePID -isnot [UInt32]) {
            Write-Host "RClone has been closed"
            break
        }
        if ($i -ge $GracefulCloseTimeout) {
            Write-Host "RClone has not closed gracefully"
            Write-Host "y/Y to attempt to forcibly close RClone, anything else to exit"
            $Choice = Read-Host
            if ($Choice -in "y","Y") {
                Stop-RClone -Force
            } else {
                Exit 1
            }
        }
        $i++
    }
}

function Hide-RClone {
    #Hides the RClone console window launched by this script
    [User32]::ShowWindow($([System.Diagnostics.Process]::GetProcessByID($Script:RClonePID).MainwindowHandle),'Hide')|Out-Null
}

function Check-RClone {
    #Checks if an RClone instance with the same arguments as this script would use is already open
    #and returns true or false

    $Script:RClonePID = Get-RClonePID
    if ($Script:RClonePID -is [UInt32]) {
        $true
        return
    } else {
        $false
        return
    }
}

function Check-DriveLetter {
    while ($true) {
        if (Check-RClone) {
            foreach ($Drive in (PSDrive)) {
                if ($Drive.Name -eq $DriveLetter -and $Drive.DisplayRoot -eq $DriveRoot) {
                    write-host "$DriveLetter drive has been mounted"
                    return
                }
            }
                Start-Sleep -Seconds 5
        } else {
            Write-Host "RClone has stopped without mounting the drive"
            Exit-Timer 1
        }
    }
}

function Exit-Timer {
    #Exits with specified after a timeout period

    param([int]$code = 0)
    Start-Sleep -Seconds $ConsoleExitTimeout
    exit $code
}

$RClonePID = $null
if (Check-RClone) {
    Write-Host "RClone is already running"
    Stop-RClone
} else {
    Write-Host "RClone is not running"
    Start-RClone
    Check-DriveLetter
    Hide-RClone
}
Exit-Timer 0