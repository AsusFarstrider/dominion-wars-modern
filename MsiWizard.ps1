Table InstallUISequence '`Action` CHAR(72) NOT NULL, `Condition` CHAR(255), `Sequence` SHORT' Action
Table Dialog '`Dialog` CHAR(72) NOT NULL, `HCentering` SHORT NOT NULL, `VCentering` SHORT NOT NULL, `Width` SHORT NOT NULL, `Height` SHORT NOT NULL, `Attributes` LONG, `Title` CHAR(128) LOCALIZABLE, `Control_First` CHAR(50) NOT NULL, `Control_Default` CHAR(50), `Control_Cancel` CHAR(50)' Dialog
SQL 'CREATE TABLE `Control` (`Dialog_` CHAR(72) NOT NULL, `Control` CHAR(50) NOT NULL, `Type` CHAR(20) NOT NULL, `X` SHORT NOT NULL, `Y` SHORT NOT NULL, `Width` SHORT NOT NULL, `Height` SHORT NOT NULL, `Attributes` LONG, `Property` CHAR(72), `Text` CHAR(0) LOCALIZABLE, `Control_Next` CHAR(50), `Help` CHAR(50) LOCALIZABLE PRIMARY KEY `Dialog_`, `Control`)'
SQL 'CREATE TABLE `ControlEvent` (`Dialog_` CHAR(72) NOT NULL, `Control_` CHAR(50) NOT NULL, `Event` CHAR(50) NOT NULL, `Argument` CHAR(255) NOT NULL, `Condition` CHAR(255), `Ordering` SHORT PRIMARY KEY `Dialog_`, `Control_`, `Event`, `Argument`, `Condition`)'
Table TextStyle '`TextStyle` CHAR(72) NOT NULL, `FaceName` CHAR(32) NOT NULL LOCALIZABLE, `Size` SHORT NOT NULL, `Color` LONG, `StyleBits` SHORT' TextStyle
Row TextStyle 'TextStyle,FaceName,Size,Color,StyleBits' "'Normal','Segoe UI',9,0,0"
Row TextStyle 'TextStyle,FaceName,Size,Color,StyleBits' "'Heading','Segoe UI',12,7757065,1"
Row Property 'Property,Value' "'DefaultUIFont','Normal'"
function Publish($id,$eventName,$arg,$order=1){
    Row ControlEvent 'Dialog_,Control_,Event,Argument,Condition,Ordering' "'$page','$id','$eventName','$arg','1',$order"
}
function Button($id,$caption,$x,$next){
    Row Control 'Dialog_,Control,Type,X,Y,Width,Height,Attributes,Text,Control_Next' "'$page','$id','PushButton',$x,167,68,19,3,'$caption','$next'"
}
function Page($page,$heading,$body,$first,$default,$cancel){
    Row Dialog 'Dialog,HCentering,VCentering,Width,Height,Attributes,Title,Control_First,Control_Default,Control_Cancel' "'$page',50,50,360,200,3,'Dominion Wars Modernizer   |   0.9.0-alpha','$first','$default','$cancel'"
    Row Control 'Dialog_,Control,Type,X,Y,Width,Height,Attributes,Text' "'$page','Header','Text',16,13,330,24,3,'{\Heading}$heading'"
    Row Control 'Dialog_,Control,Type,X,Y,Width,Height,Attributes,Text' "'$page','Body','Text',16,49,324,76,3,'$body'"
    Row Control 'Dialog_,Control,Type,X,Y,Width,Height,Attributes,Text' "'$page','Note','Text',16,131,324,19,3,'Your original game and saves are kept separately.'"
    Row Control 'Dialog_,Control,Type,X,Y,Width,Height,Attributes' "'$page','Rule','Line',0,155,360,1,3"
    if($cancel -eq 'Cancel'){
        Button Cancel '&Cancel' 276 $first
        Publish Cancel EndDialog Exit
    } else {
        Button Finish '&Finish' 276 $first
        Publish Finish EndDialog Return
    }
}
Page Welcome 'Install Dominion Wars Modernizer' 'Choose Install to select your game folder. Use your original North American CD or mounted image and official 1.04 patch, or an existing 1.04 installation.' Install Install Cancel
$page='Welcome'
Button Install '&Install' 202 Cancel
# Keep the confirmed choice in the UI session. REMOVE and REINSTALL are
# execution requests, not a reliable indication of intent after ExecuteAction.
Publish Install '[DwChoice]' Install
Publish Install EndDialog Return 2
Page Maintain 'Manage Dominion Wars Modernizer' 'Repair restores the launcher and compatibility files or resumes an unfinished installation. Remove uninstalls the Modernizer and its desktop shortcut without deleting the game or your saves.' Repair Repair Cancel
$page='Maintain'
Button Repair '&Repair' 128 RemoveTools
Button RemoveTools '&Remove...' 202 Cancel
Publish Repair ReinstallMode omus
Publish Repair Reinstall ALL 2
Publish Repair '[DwChoice]' Repair 3
Publish Repair EndDialog Return 4
Publish RemoveTools NewDialog Confirm
Page Confirm 'Remove Dominion Wars Modernizer?' 'Remove the launcher, managed shortcut and compatibility files. Original game files, saved games and personal settings will stay on this computer.' Back Back Cancel
$page='Confirm'
Button Back '< &Back' 128 RemoveNow
Button RemoveNow '&Remove' 202 Cancel
Publish Back NewDialog Maintain
Publish RemoveNow '[DwChoice]' Remove
Publish RemoveNow Remove ALL 2
Publish RemoveNow EndDialog Return 3
Page Removed 'Modernizer removed' 'Your original game and saved games are still in your game folder.' Finish Finish Finish
Table CustomAction '`Action` CHAR(72) NOT NULL, `Type` SHORT NOT NULL, `Source` CHAR(72), `Target` CHAR(255)' Action
foreach($mode in 'Install','Repair','Remove'){
    Row CustomAction 'Action,Type,Source,Target' "'Game$mode',18,'$hostFile','$mode'"
}
# Remove the managed game files before allowing Windows to delete their maintenance engine.
Row InstallExecuteSequence 'Action,Condition,Sequence' "'GameRemove','Installed AND REMOVE~=`"ALL`" AND NOT UPGRADINGPRODUCTCODE',450"
Row InstallUISequence 'Action,Condition,Sequence' "'GameInstall','DwChoice=`"Install`" AND NOT REMOVE',1050"
Row InstallUISequence 'Action,Condition,Sequence' "'GameRepair','DwChoice=`"Repair`" AND NOT REMOVE',1060"
Row InstallUISequence 'Action,Condition,Sequence' "'Removed','DwChoice=`"Remove`" OR REMOVE~=`"ALL`"',1100"
Page Failed 'Setup could not finish' 'Windows Installer reported a failure. Check the installation log and Windows Security protection history before continuing.' Finish Finish Finish
foreach($step in @('CostInitialize,100','FileCost,200','CostFinalize,300','ExecuteAction,1000','Failed,-3')){
    $name,$seq=$step.Split(',')
    Row InstallUISequence 'Action,Sequence' "'$name',$seq"
}
Row InstallUISequence 'Action,Condition,Sequence' "'Welcome','NOT Installed',400"
Row InstallUISequence 'Action,Condition,Sequence' "'Maintain','Installed AND NOT REMOVE AND NOT REINSTALL',500"
