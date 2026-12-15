#RequireAdmin
#Region ;**** Directives created by AutoIt3Wrapper_GUI ****
#AutoIt3Wrapper_Res_Comment=Originally made by Zachary King, thanks to Ben Coombe for the source code. Fixed Release by St. Jimmy
#AutoIt3Wrapper_Res_Description=Autoit Pet Dance Trainer
#AutoIt3Wrapper_Res_Fileversion=69
#AutoIt3Wrapper_Add_Constants=n
#EndRegion ;**** Directives created by AutoIt3Wrapper_GUI ****
#include <Array.au3>
#include <Misc.au3>
#include <ScreenCapture.au3>
;Credits to Zachary King and Ben Coombe for this project
;Fix/Addon Release by St. Jimmy
WinActivate("Wizard101")
;Only one copy may run at a time (two copies at once both press keys and scramble the inputs)
If _Singleton("DanceBotV2Diag", 1) = 0 Then
   MsgBox(48, "Dance Bot already running", "Another copy of the Dance Bot is already running. Close it first (right-click the green AutoIt icon in the system tray and choose Exit), then start this again.")
   Exit
EndIf
;CALIBRATION: saves screenshots of the arrow area into a "captures" folder so detection can be tuned. Set to False to turn off.
Local $Calibrate = True
Local $iCaps = 0
Local $tCap = TimerInit()
;Diagnostic startup popup: proves which file is running and whether the log can be written next to it
Local $iLogTest = FileWriteLine(@ScriptDir & "\DanceBot_log.txt", "startup " & @HOUR & ":" & @MIN & ":" & @SEC)
Local $sLogWhere = @ScriptDir & "\DanceBot_log.txt"
If $iLogTest <> 1 Then $sLogWhere = @TempDir & "\DanceBot_log.txt  (script folder is NOT writable)"
MsgBox(64, "Dance Bot DIAGNOSTIC build", "This is the diagnostic version." & @CRLF & @CRLF & "Running file: " & @ScriptFullPath & @CRLF & "Log file: " & $sLogWhere & @CRLF & @CRLF & "(closes itself in 20 seconds, or click OK)", 20)
HotKeySet("q", "_Exit")
Local $Loop = 1
Local $Times = InputBox("Games to play", "Please enter current energy")
Local $Age = InputBox("Cost to play?", "2 = Baby, 4 = Teen, 6 = Adult, 8 = Ancient, 10 = Epic, 12 = Mega, 14 = Ultra")
Local $Level = InputBox("What Level", "W = Wizard City, K = Krokotopia, M = Marlybone, S = MooShu, D = Dragonspyre")
Local $Delay = 350
$Times = Floor($Times/$Age)
Local $Energy = InputBox("Do you want to buy energy when you run out?", "Y or N")
WinActivate("Wizard101")
Local $ClientPos = WinGetPos("Wizard101")
_Log("DIAGNOSTIC BUILD (fix-directional-inputs). Window x,y,w,h = " & $ClientPos[0] & "," & $ClientPos[1] & "," & $ClientPos[2] & "," & $ClientPos[3])
While $Loop <= $Times
   Send("x")
   Sleep(300)
   If($Level = "W") Then
	  MouseClick("Left", $ClientPos[0] + 222, $ClientPos[1] + 462)
   EndIf
   If($Level = "K") Then
	  MouseClick("Left", $ClientPos[0] + 310, $ClientPos[1] + 460)
   EndIf
   If($Level = "M") Then
	  MouseClick("Left", $ClientPos[0] + 403, $ClientPos[1] + 459)
   EndIf
   If($Level = "S") Then
	  MouseClick("Left", $ClientPos[0] + 495, $ClientPos[1] + 462)
   EndIf
   If($Level = "D") Then
	  MouseClick("Left", $ClientPos[0] + 590, $ClientPos[1] + 470)
   EndIf
   MouseClick("Left", $ClientPos[0] + 590, $ClientPos[1] + 545)
   Sleep(250)
   MouseMove($ClientPos[0] + 639,$ClientPos[1] + 405,50)
   Sleep(250)
   Local $MoveArray[7] = []
   ;first break point fixed 7-20-19 St. Jimmy
   _Log("Clicked into dance, waiting for load screen to end")
   Local $tLoad = TimerInit()
   While PixelGetColor($ClientPos[0] + 332, $ClientPos[1] + 209) = 0x8B0C30
	  If TimerDiff($tLoad) > 3000 Then
		 _LogPixels($ClientPos, "still on load screen")
		 $tLoad = TimerInit()
	  EndIf
	  Sleep(20)
   WEnd
   ;pixelsearch check for exit button in dance to verify client has loaded, 10-17-20 by St. Jimmy
   ConsoleWrite("Entering Dance... ")
   _Log("Load screen over, waiting for dance to load")
   Local $tWait = TimerInit()
   While Not PixelGetColor($ClientPos[0] + 787, $ClientPos[1] + 609) = 0xEF0000
	  If TimerDiff($tWait) > 3000 Then
		 _LogPixels($ClientPos, "still waiting for dance to load")
		 $tWait = TimerInit()
	  EndIf
	  Sleep(50)
   WEnd
   ConsoleWrite("...Dance Loaded")
   _Log("Dance loaded, starting move detection")
   If $Calibrate Then
	  DirCreate(@ScriptDir & "\captures")
	  _ScreenCapture_Capture(@ScriptDir & "\captures\00_full_window.png", $ClientPos[0], $ClientPos[1], $ClientPos[0] + $ClientPos[2], $ClientPos[1] + $ClientPos[3], False)
   EndIf
   For $Round = 2 to 6
	  Local $Moves = 0
	  Local $tLog = TimerInit()
	  _Log("Round " & $Round & ": looking for " & ($Round + 1) & " moves")
	  While $Moves <= $Round
		 If TimerDiff($tLog) > 3000 Then
			_LogPixels($ClientPos, "round " & $Round & ", no new move for 3s (moves so far: " & $Moves & ")")
			$tLog = TimerInit()
		 EndIf
		 If $Calibrate And $iCaps < 60 And TimerDiff($tCap) > 250 Then
			$iCaps += 1
			_ScreenCapture_Capture(@ScriptDir & "\captures\r" & $Round & "_" & StringFormat("%03d", $iCaps) & "_" & @HOUR & @MIN & @SEC & ".png", $ClientPos[0] + 260, $ClientPos[1] + 440, $ClientPos[0] + 560, $ClientPos[1] + 630, False)
			$tCap = TimerInit()
		 EndIf
		 PixelSearch($ClientPos[0] + 403, $ClientPos[1] + 560, $ClientPos[0] + 403, $ClientPos[1] + 560, 0xF4E940, 15)
		 If Not(@error) Then
			PixelSearch($ClientPos[0] + 409, $ClientPos[1] + 568, $ClientPos[0] + 409, $ClientPos[1] + 568, 0xCCBD17, 15)
			If Not(@Error) Then
			   ConsoleWrite("UP, ")
				_Log("detected UP")
			   _ArrayInsert($MoveArray, $Moves, "Up")
			Else
			   ConsoleWrite("DOWN, ")
				_Log("detected DOWN")
			   _ArrayInsert($MoveArray, $Moves, "Down")
			EndIf
			$Moves = $Moves + 1
			Sleep(200)
		 EndIf
		 PixelSearch($ClientPos[0] + 415, $ClientPos[1] + 571, $ClientPos[0] + 415, $ClientPos[1] + 571, 0xF1E516, 15)
		 If Not(@error) Then
			;second break point fixed 7-20-19 St. Jimmy
			;BREAK POINT REVERTED TO ORIGINAL 10-16-20 BY ST.JIMMY FOR 2020 SPRING/SUMMER UPDATE
			;If break point here, replace current line with line below.
			;PixelSearch($ClientPos[0] + 400, $ClientPos[1] + 582, $ClientPos[0] + 400, $ClientPos[1] + 582, 0x978917, 15)
			PixelSearch($ClientPos[0] + 389, $ClientPos[1] + 571, $ClientPos[0] + 489, $ClientPos[1] + 571, 0x87831D, 15)
			If Not(@Error) Then
			   ConsoleWrite("LEFT, ")
				   _Log("detected LEFT")
			   _ArrayInsert($MoveArray, $Moves, "Left")
			Else
			   ConsoleWrite("RIGHT, ")
				   _Log("detected RIGHT")
			   _ArrayInsert($MoveArray, $Moves, "Right")
			EndIf
			$Moves = $Moves + 1
			Sleep(200)
		 EndIf
	  WEnd
	  Sleep(400)
	  For $i = 0 to $Moves
		 If $MoveArray[$i] == "Down" Then
			ConsoleWrite("Sending Down, ")
			_PressKey("s")
			$Delay = Random(250,450)
			Sleep($Delay)
		 ElseIf $MoveArray[$i] == "Up" Then
			ConsoleWrite("Sending Up, ")
			_PressKey("w")
			$Delay = Random(250,450)
			Sleep($Delay)
		 ElseIf $MoveArray[$i] == "Right" Then
			ConsoleWrite("Sending Right, ")
			_PressKey("d")
			$Delay = Random(250,450)
			Sleep($Delay)
		 ElseIf $MoveArray[$i] == "Left" Then
			ConsoleWrite("Sending Left, ")
			_PressKey("a")
			$Delay = Random(250,450)
			Sleep($Delay)
		 EndIf
	  Next
   Next
   Sleep(2500)
   MouseClick("Left", $ClientPos[0] + 582, $ClientPos[1] + 536)
   Sleep(200)
   MouseClick("Left", $ClientPos[0] + 219, $ClientPos[1] + 465)
   Sleep(200)
   MouseClick("Left", $ClientPos[0] + 584, $ClientPos[1] + 536)
   Sleep(200)
   MouseClick("Left", $ClientPos[0] + 224, $ClientPos[1] + 537)
   ;last updated 7-21-19 by St. Jimmy. Fix release designed for 11a community
   $Loaded = False
   While $Loaded == False
	  ;updated 10-16-20 by St. Jimmy. Replaced PS check with new pet emblem
	  PixelSearch($ClientPos[0] + 271, $ClientPos[1] + 555, $ClientPos[0] + 271, $ClientPos[1] + 555, 0xEF7EB8, 5)
	  If Not(@Error) Then
		 $Loaded = True
	  Else
		 Sleep(50)
	  EndIf
   WEnd
   $Loop = $Loop + 1
   ;Buy Energy
   ;Fixed/Improved 10-17-20 by St. Jimmy, changed for new UI updates and now infinitely loops till pet levels up or out of crowns
   If($Energy = "Y") Then
	  If($Loop > $Times) Then
		 Send("x")
		 MouseClick("Left", $ClientPos[0] + 396, $ClientPos[1] + 536)
		 Sleep(150)
		 MouseClick("Left", $ClientPos[0] + 398, $ClientPos[1] + 366)
		 Sleep(150)
		 MouseClick("Left", $ClientPos[0] + 336, $ClientPos[1] + 421)
		 Sleep(150)
		 MouseClick("Left", $ClientPos[0] + 403, $ClientPos[1] + 428)
		 Sleep(150)
		 $Loop = 1
	  EndIf
   EndIf
WEnd

;Fix for "directional inputs not working" (issue #1): a plain Send("w") only holds the key for ~5ms,
;which the game can miss. Hold each key down long enough to register, and make sure the game has focus.
Func _PressKey($sKey)
   If Not WinActive("Wizard101") Then
	  WinActivate("Wizard101")
	  WinWaitActive("Wizard101", "", 2)
   EndIf
   _Log("Sending key " & $sKey)
   Send("{" & $sKey & " down}")
   Sleep(75)
   Send("{" & $sKey & " up}")
EndFunc

;Diagnostics: writes DanceBot_log.txt next to the script (and to the console if run from SciTE)
Func _Log($sText)
   ConsoleWrite($sText & @CRLF)
   Local $sLine = @HOUR & ":" & @MIN & ":" & @SEC & " " & $sText
   ;fall back to the temp folder if the script folder can't be written to
   If FileWriteLine(@ScriptDir & "\DanceBot_log.txt", $sLine) <> 1 Then FileWriteLine(@TempDir & "\DanceBot_log.txt", $sLine)
EndFunc

;Logs the colour at every spot the bot checks, with the colour it expects, so mismatches are easy to see
Func _LogPixels($aPos, $sLabel)
   Local $s = $sLabel & " | "
   $s &= "load(332,209)=" & Hex(PixelGetColor($aPos[0] + 332, $aPos[1] + 209), 6) & " [loading screen is 8B0C30] "
   $s &= "dance(787,609)=" & Hex(PixelGetColor($aPos[0] + 787, $aPos[1] + 609), 6) & " [want EF0000] "
   $s &= "vert(403,560)=" & Hex(PixelGetColor($aPos[0] + 403, $aPos[1] + 560), 6) & " [want F4E940] "
   $s &= "vert2(409,568)=" & Hex(PixelGetColor($aPos[0] + 409, $aPos[1] + 568), 6) & " [CCBD17] "
   $s &= "horiz(415,571)=" & Hex(PixelGetColor($aPos[0] + 415, $aPos[1] + 571), 6) & " [want F1E516] "
   $s &= "pet(271,555)=" & Hex(PixelGetColor($aPos[0] + 271, $aPos[1] + 555), 6) & " [want EF7EB8]"
   _Log($s)
EndFunc

Func _Exit()
   ProcessClose("DanceBot.au3")
   Exit
EndFunc
