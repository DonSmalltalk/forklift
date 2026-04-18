# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What This Is

ForkLift 4, your all-in-one solution for efficient file management and seamless file transfers, across multiple platforms and services. We understand that accessing, organizing, synchronizing, and sharing your files should be hassle-free, especially as the landscape of file sharing evolves with the increasing importance of cloud service providers such as Dropbox, Amazon S3, Google Drive, and OneDrive.
ForkLift combines the power of a robust file manager with versatile file transfer capabilities, seamlessly bridging the gap between your local and remote files. Whether you're dealing with cloud services or more traditional FTP and SFTP servers, ForkLift streamlines your file management and transfers, making them smoother than ever.


Graphical User Interface
ForkLift is a dual pane file manager and file transfer client. Two panes in file managers and FTP clients are incredibly useful because they allow users to view and interact with two separate folders simultaneously. This design enhances productivity by simplifying file transfers, enabling easy comparison and synchronization between two locations, and streamlining tasks such as copying, moving, and organizing files. It reduces the need to switch back and forth between folders, making file management more efficient and intuitive.
The main parts of the ForkLift GUI
The two panes are positioned in the middle of the window. With both panes centrally located, you can easily focus your attention on the primary content, making it intuitive to manage files and folders side by side.
Sidebar: Positioned on the left-hand side of the ForkLift window, it presents devices, connections, and shares at the top. Additionally, the sidebar houses favorites that can be organized into groups.
Preview Pane: Positioned on the right-hand side of the ForkLift window, it offers three display options. You can show the Info Window, providing information and previews of selected items, or switch to Activities or the Log.
Above the panes, you will find the path bar, which includes the status bar. The path bar displays the location, while the status bar provides information about selected items, including their number and size, as well as the remaining free space.
Situated above the path bar, you can access the tab bar, which houses open tabs for efficient navigation and organization.
At the top of the ForkLift window, you will find the toolbar, housing commonly used commands for easy access. You have the flexibility to customize the toolbar to suit your preferences.

Many elements of the GUI can be toggled on or off via the View menu. You have three view options to choose from: list, column, and icon. You can arrange the panes either vertically or horizontally, and even select to display a single pane if desired.

ForkLift is a robust file manager and an FTP client. However, the term "FTP client" doesn't fully capture the capabilities of ForkLift, as it allows you to connect to remote and local locations using a wide range of protocols, including:
SFTP
FTP
FTP TLS

You can connect to remote locations from the Connect Panel. The required credentials for connection vary depending on the chosen protocol. Typically, you will need to provide the address of the target location along with a username and password combination for authentication.

## How to connect to an ftp/SFTP server

Click the Connect button in the Toolbar to open the Connect Panel
Set the protocol to ftp/SFTP
In the Server field, input the domain name or IP address of your server
Provide your username in the Username field
Enter your password into the Password field. If you prefer to use a private key for server access, click the key icon in the password field and add your key. You can also add passphrase-protected keys using this method
Toggle the "Show Advanced" setting if you need to specify additional settings, such as a custom port number or assigning a color to your connection
If you want to save this connection as a favorite, click "Add to favorites"
Finally, click "Connect" to establish the connection to your server
You can connect in a very similar way using almost all other protocols, 


File Management Basics
In ForkLift, file management becomes remarkably straightforward, not only due to its dual-pane interface but also because of the comprehensive set of features and tools that ForkLift offers. In this section, we will focus on fundamental file management actions to help you get started quickly. Keep in mind that ForkLift offers a wide range of advanced file management options beyond what's covered here.
Navigating your Folders
Navigating your folder structure in ForkLift is straightforward. To access a folder, simply double-click it or select it and use the Command-Down Arrow keyboard shortcut. If you want to go back to the parent folder, then click the Back button in the toolbar, or use the Command-Up Arrow keyboard shortcut. You can also use the favorites in the sidebar or the sections of the path bar to navigate.
Opening Files
To open a file, just double-click the file, or select it and use the Command-Down Arrow keyboard shortcut. You can also open a selected file by choosing "Open" or "Open with" from the right-click context menu or the File menu.
Creating New Folders
To create a new empty folder, simply select File > New Folder from the menu.
If you wish to move selected items into the newly created folder, choose "File > New Folder with Selection" from the menu.
Creating New Files
ForkLift allows you to generate a new, empty file within any folder, even when connected to remote volumes. To create a new file, select File > New File from the menu.
Sorting and Arranging Items
You can use various attributes like Name, Date, Size, and more to effectively organize your files and folders.
Sorting
To sort items within the active pane by a specific criteria:
Click the corresponding column header in list view to sort items by the chosen attribute. Click the column header again to reverse the sorting direction.
Go to View > Sort by in the menu to select your preferred sorting criteria. Opt for "Descending Order" to arrange items in descending order.
Hold down the Option key and click the "Group by" toolbar button in the Toolbar to choose your criteria for sorting.
Arranging
To arrange items into groups:
Access View > Group by from the menu and specify the attribute you want to use for creating groups.
Click the "Group by" button in the toolbar and select your desired criteria for grouping.
Copying Files and Folders
To copy files and/or folders, first open the two locations you wish to copy between using the two panes in ForkLift.
You can use different methods to copy the selected items from the active pane into the opposite, inactive pane:
Select the items you want to copy and choose Commands > Copy to from the menu.
Select the items you want to copy and click the Copy to icon in the toolbar.
If you want to copy locally, hold down the Option key and drag the file into the other pane. When you do that, a plus sign appears next to the mouse pointer, indicating that the item will be copied and not moved.
On remote connections, simply drag the selected file into the other pane to copy it. The plus sign next to the pointer appears to indicate that you are copying.
Right-click the selected items and select Copy from the context menu. Hold down the Option key and right-click inside the other pane on an empty space or on an item and select Paste.
Select the items you want to copy and use the Command-C keyboard shortcut, switch to the other pane and use the Command-V keyboard command.
To make a copy of an item within the same folder, select the item and choose File > Duplicate or use the Command–D keyboard shortcut.
Moving Files and Folders
To move files and/or folders, first open the two locations you wish to move between using the two panes in ForkLift.
You can use different methods to move the selected items from the active pane into the opposite, inactive pane:
Select the items you want to move and choose Commands > Move to from the menu.
Select the file you want to move and click the Move to icon in the toolbar.
Locally, drag the file into the other pane.
On remote connections, hold down the Command key and drag the selected file into the other pane to move it. The arrow with the plus sign in the green circle turns into the normal mouse pointer to indicate that you are moving.
Right-click the selected file and select Copy from the context menu. Hold down the Option key and right-click inside the other pane on an empty space or on an item and select Move Here.
Select the file you want to move and use the Command-C keyboard shortcut, switch to the other pane and use the Command-Option-V keyboard command.
Conflict Handling
If a conflict arises during a copy or move operation, ForkLift will present you with options to resolve the issue and choose what to do with the conflicting files or folders.

In the case of Files, you can choose from the options:
Replace
Replace Older
Keep Both
Skip
Stop
The "Replace Older" option replaces the item with the older modification date with the item having the newer modification date.
For folders, you can also select "Merge." This option tries to combine the contents of both folders. If there are conflicts with subitem names inside the folder, a conflict window will appear again for you to resolve.
Deleting Items
Move to Trash
Drag items over the Trash can in the Dock or use the Delete toolbar button. You can also select "Move to Trash" from the right-click context menu or the Commands menu. The Command-Backspace keyboard shortcut accomplishes this as well.
Permanent Deletion
To delete items permanently without using the Trash, hold down the Option key and select "Delete" from the right-click context menu or the Commands menu. The Command-Option-Backspace keyboard shortcut also permanently deletes selected items.
Before permanently deleting an item, ForkLift always asks for confirmation to ensure you don't delete items accidentally.
Remote Volumes
Note that moving items to the Trash is not available on remote volumes. In such cases, the "Move to Trash" option is automatically replaced by "Delete."
Searching and Filtering
ForkLift offers two search engines: its own search engine and macOS's Spotlight search.
ForkLift Search
ForkLift's search method employs brute-force to find items matching your criteria. It scans through all files one by one within the active pane's location. This comprehensive search can take more time but also works seamlessly with remote connections. Enabling the "Search in Subfolders" option extends the search to all subfolders within the selected location.
Spotlight Search
Spotlight search utilizes Finder's metadata, delivering almost instant results. It not only searches by file name but also examines file content for matches. Spotlights Search only works locally.
How to Search In ForkLift
Open the location you want to search within ForkLift
Click into the Search field located in the Toolbar or use the Command-F keyboard shortcut.
Click the magnifying glass icon within the Search Field to specify your search criteria. Make sure to check the option "Search in Subfolders" if needed.
Enter your search term and hit Enter

## Build & Run

The Xcode project is generated from `project.yml` using [XcodeGen](https://github.com/yonaskolb/XcodeGen):

```bash
xcodegen generate        # Regenerate .xcodeproj from project.yml
xcodebuild -scheme ForkLift -configuration Debug build   # Build from CLI
```

Open in Xcode: `open ForkLift.xcodeproj` (gitignored, so regenerate with xcodegen first).

- Deployment target: macOS 14.0
- Swift 5.9, Xcode 16+
- Dependencies: SSH Client & Server framework in Swift uses https://github.com/orlandos-nl/Citadel library via Swift Package Manager

## Architecture



