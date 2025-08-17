# RClone Network Drive Mounter

This is a script for mounting and gracefully dismounting RClone remotes as network drives in Windows while allowing for interactive password entry for the configuration file and hiding the console window afterwards.

RClone's mount functionality requires installation of WinFSP.

https://winfsp.dev/rel/

## Usage

After configuring, just run the PowerShell Script or the .bat launcher.  If no RClone process matching the command line specified by the script's configuration is running, the script will start RClone and mount your drive.  If a matching process is running, it will instead close it.

Two console windows will be opened, one for the script status, and one for the RClone process.  After successful mounting the RClone window will be hidden and the status window will close after a timeout.  If the RClone config file is encrypted both windows will stay open until you enter the correct password.

Configuration variables are at the top of the PowerShell Script.  There is also a simple .bat file provided for quick running via double click or copy > paste shortcut.  Edit the folder path and script name as needed.

## Configuration

#### $DriveLetter

The drive letter you wish to mount to, without a colon.

#### $ServerDisplayName

Name of "server" displayed in file explorer as if this was was a normal share with a UNC path.

#### $ShareDisplayName

Name of "share"/"folder" displayed in file explorer as if this was was a normal share with a UNC path.

#### $RCloneRemoteName

Name of the RClone remote to be mounted.

#### $RCloneRemotePath

Folder path in the RClone remote to be mounted.

#### $RClonePath

Path to the RClone executable.

#### $RCloneConfigFile

Path to the config file that RClone should use.

#### $EarlyFailWaitTime

Time in seconds before script will first check if RClone started successfully.

#### $StartupTimeout

Time in seconds after which script will stop checking if RClone has started successfully and then notify you and close.

#### $GracefulCloseTimeout

Time in seconds after a graceful close request script will wait before asking if you would like to forcefully kill the process.

#### $ConsoleExitTimeout

Time in seconds the status window will remain open after finishing starting or stopping RClone