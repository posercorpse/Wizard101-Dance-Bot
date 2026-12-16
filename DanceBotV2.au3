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
;Where the dance arrow sits, measured from real screenshots: offsets from the top-left of the game window
Global Const $ARROW_X = 408
Global Const $ARROW_Y = 576
Global $gSnaps = 0
;Credits to Zachary King and Ben Coombe for this project
;Fix/Addon Release by St. Jimmy
WinActivate("Wizard101")
;Only one copy may run at a time (two copies at once both press keys and scramble the inputs)
If _Singleton("DanceBotV2Diag", 1) = 0 Then
   MsgBox(48, "Dance Bot already running", "Another copy of the Dance Bot is already running. Close it first (right-click the green AutoIt icon in the system tray and choose Exit), then start this again.")
   Exit
EndIf
;CALIBRATION: saves screenshots of the arrow area into a "captures" folder so detection can be tuned. Set to False to turn off.
Local $Calibrate = False
Local $iCaps = 0
Local $tCap = TimerInit()
;Diagnostic startup popup: proves which file is running and whether the log can be written next to it
Local $iLogTest = FileWriteLine(@ScriptDir & "\DanceBot_log.txt", "startup " & @HOUR & ":" & @MIN & ":" & @SEC)
Local $sLogWhere = @ScriptDir & "\DanceBot_log.txt"
If $iLogTest <> 1 Then $sLogWhere = @TempDir & "\DanceBot_log.txt  (script folder is NOT writable)"
MsgBox(64, "Dance Bot build v3 - new arrow detection", "This is build v3 (new arrow detection)." & @CRLF & @CRLF & "Running file: " & @ScriptFullPath & @CRLF & "Log file: " & $sLogWhere & @CRLF & @CRLF & "(closes itself in 20 seconds, or click OK)", 20)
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
_Log("BUILD v3 new arrow detection (fix-directional-inputs). Window x,y,w,h = " & $ClientPos[0] & "," & $ClientPos[1] & "," & $ClientPos[2] & "," & $ClientPos[3])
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
   While (Not _IsRed(PixelGetColor($ClientPos[0] + 787, $ClientPos[1] + 609))) And (TimerDiff($tWait) < 20000)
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
      Local $MoveArray[7]      ; fresh list every round (the old one carried moves over from earlier rounds)
      For $ci = 0 To 6
         $MoveArray[$ci] = ""
      Next
      Local $bSeen = False     ; True while an arrow we already counted is still on screen
      Local $tSeen = TimerInit()
      Local $tLog = TimerInit()
      Local $tRead = TimerInit()
      Local $sDir = ""
      _Log("Round " & $Round & ": looking for " & ($Round + 1) & " moves")
      While $Moves <= $Round
         If TimerDiff($tLog) > 3000 Then
            _LogPixels($ClientPos, "round " & $Round & ", no new move for 3s (moves so far: " & $Moves & ")")
            _SnapStuck($ClientPos)
            If $Moves >= 1 And _GoVisible($ClientPos) Then
               _Log("GO! is showing but only " & $Moves & " of " & ($Round + 1) & " arrows were read, moving on with what we have")
               ExitLoop
            EndIf
            $tLog = TimerInit()
         EndIf
         If $Calibrate And $iCaps < 60 And TimerDiff($tCap) > 250 Then
            $iCaps += 1
            _ScreenCapture_Capture(@ScriptDir & "\captures\r" & $Round & "_" & StringFormat("%03d", $iCaps) & "_" & @HOUR & @MIN & @SEC & ".png", $ClientPos[0] + 260, $ClientPos[1] + 440, $ClientPos[0] + 560, $ClientPos[1] + 630, False)
            $tCap = TimerInit()
         EndIf
         If $bSeen Then
            ;wait for the arrow we just counted to go away, so one arrow is never counted twice
            If (Not _ArrowPresent($ClientPos)) Or TimerDiff($tSeen) > 1200 Then $bSeen = False
         Else
            $tRead = TimerInit()
            $sDir = _ReadArrow($ClientPos)
            If $sDir <> "" Then
               $MoveArray[$Moves] = $sDir
               $Moves += 1
               $bSeen = True
               $tSeen = TimerInit()
               $tLog = TimerInit()
               _Log("detected " & StringUpper($sDir) & " (" & $Moves & " of " & ($Round + 1) & ", read took " & Round(TimerDiff($tRead)) & " ms)")
            EndIf
         EndIf
         Sleep(10)
      WEnd
      ;wait for the green GO! banner before pressing anything (gives up after 4 seconds and presses anyway)
      Local $tGo = TimerInit()
      While (Not _GoVisible($ClientPos)) And (TimerDiff($tGo) < 4000)
         Sleep(15)
      WEnd
      _Log("Round " & $Round & ": GO! after " & Round(TimerDiff($tGo)) & " ms, sending " & $Moves & " keys")
      Sleep(250)
      For $i = 0 To $Moves - 1
         Switch $MoveArray[$i]
            Case "Down"
               _PressKey("s")
            Case "Up"
               _PressKey("w")
            Case "Right"
               _PressKey("d")
            Case "Left"
               _PressKey("a")
         EndSwitch
         Sleep(Random(250, 450, 1))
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

;Is this the yellow of a dance arrow? Thresholds measured from real screenshots of the game (bright and faded arrows)
Func _IsYellow($iColor)
   Local $r = BitAND(BitShift($iColor, 16), 0xFF)
   Local $g = BitAND(BitShift($iColor, 8), 0xFF)
   Local $b = BitAND($iColor, 0xFF)
   Return ($r >= 160 And $g >= 145 And ($r - $b) >= 100 And ($r - $g) <= 35)
EndFunc

;Is this the red of the dance game's exit button?
Func _IsRed($iColor)
   Local $r = BitAND(BitShift($iColor, 16), 0xFF)
   Local $g = BitAND(BitShift($iColor, 8), 0xFF)
   Local $b = BitAND($iColor, 0xFF)
   Return ($r >= 224 And $g <= 80 And $b <= 80)
EndFunc

;Yellow test for the pixel at (dx, dy) from the arrow centre
Func _Y($aWin, $dx, $dy)
   Return _IsYellow(PixelGetColor($aWin[0] + $ARROW_X + $dx, $aWin[1] + $ARROW_Y + $dy))
EndFunc

Func _ArrowPresent($aWin)
   Return _Y($aWin, 0, 0)
EndFunc

;Reads the arrow in the circle: "Up", "Down", "Left", "Right", or "" when no arrow is showing or the read is not certain.
;Step 1: a horizontal arrow is long along the middle row, a vertical one along the middle column.
;Step 2: the thick part of the arrow (the head side) tells which way it points.
Func _ReadArrow($aWin)
   If Not _Y($aWin, 0, 0) Then Return ""
   Local $d, $dx, $dy, $row = 0, $col = 0, $a = 0, $b = 0
   For $d = -16 To 16 Step 2
      If _Y($aWin, $d, 0) Then $row += 1
      If _Y($aWin, 0, $d) Then $col += 1
   Next
   If $row - $col >= 4 Then
      For $dy = -15 To 15 Step 3
         For $dx = 2 To 6 Step 2
            If _Y($aWin, -$dx, $dy) Then $a += 1
            If _Y($aWin, $dx, $dy) Then $b += 1
         Next
      Next
      If $a - $b >= 4 Then Return "Left"
      If $b - $a >= 4 Then Return "Right"
   ElseIf $col - $row >= 4 Then
      For $dx = -15 To 15 Step 3
         For $dy = 2 To 6 Step 2
            If _Y($aWin, $dx, -$dy) Then $a += 1
            If _Y($aWin, $dx, $dy) Then $b += 1
         Next
      Next
      If $a - $b >= 4 Then Return "Up"
      If $b - $a >= 4 Then Return "Down"
   EndIf
   Return ""
EndFunc

;Is the green GO! banner showing? (scans a line across the banner text)
Func _GoVisible($aWin)
   Local $x, $c, $n = 0
   For $x = 380 To 440 Step 2
      $c = PixelGetColor($aWin[0] + $x, $aWin[1] + 530)
      If BitAND(BitShift($c, 8), 0xFF) >= 200 And BitAND(BitShift($c, 16), 0xFF) <= 90 And BitAND($c, 0xFF) <= 90 Then $n += 1
   Next
   Return ($n >= 3)
EndFunc

;Saves a screenshot of the game window when the bot seems stuck (max 6 per run) so it can be inspected afterwards
Func _SnapStuck($aWin)
   If $gSnaps >= 6 Then Return
   $gSnaps += 1
   DirCreate(@ScriptDir & "\captures")
   _ScreenCapture_Capture(@ScriptDir & "\captures\stuck_" & $gSnaps & "_" & @HOUR & @MIN & @SEC & ".png", $aWin[0], $aWin[1], $aWin[0] + $aWin[2], $aWin[1] + $aWin[3], False)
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
