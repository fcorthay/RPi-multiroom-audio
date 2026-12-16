#!/usr/bin/bash

                                                                     # constants
loopPeriod=1

readonly STATE_INIT='INIT'
readonly STATE_IDLE='IDLE'
readonly STATE_MOPIDY='MOPIDY'
readonly STATE_LINE_IN='LINE_IN'
readonly STATE_BT='BLUETOOTH'

baseDirectory=$(realpath $(dirname "$0")/..)
echo $baseDirectory

INDENT='  '
debug=true

# ------------------------------------------------------------------------------
# Functions
#
pause_Mopidy() {
  if [ $debug = true ] ; then
    echo "${INDENT}${INDENT}pausing Mopidy"
    $baseDirectory/Mopidy/control.bash pause
  fi
}

play_Mopidy() {
  if [ $debug = true ] ; then
    echo "${INDENT}${INDENT}playing Mopidy"
    $baseDirectory/Mopidy/control.bash play
  fi
}

# ------------------------------------------------------------------------------
# Main loop
#
                                                                          # init
current_state=$STATE_INIT
restartMopidy=false
                                                                 # infinite loop
while true; do
  echo $current_state
                                                             # get players state
  mopidyState=`$baseDirectory/Mopidy/volume.bash state`
  lineInState=`$baseDirectory/LineIn/volume.py state`
  lineInState=`echo $lineInState | sed 's/running/playing/'`
  bluetoothState=`$baseDirectory/Bluetooth/control.bash state`
  bluetoothState=`tr -d ' .' <<< "$bluetoothState"`
  if [ $debug = true ] ; then
    echo "${INDENT}Mopidy    : $mopidyState"
    echo "${INDENT}line in   : $lineInState"
    echo "${INDENT}Bluetooth : $bluetoothState"
  fi
                                                             # state transitions
                                                                          # init
  if [ $current_state = $STATE_INIT ] ; then
    current_state=$STATE_IDLE
                                                                          # idle
  elif [ $current_state = $STATE_IDLE ] ; then
    if [ $mopidyState = 'playing' ] ; then
      current_state=$STATE_MOPIDY
    elif [ $bluetoothState = 'playing' ] ; then
      current_state=$STATE_BT
    fi
                                                                        # Mopidy
  elif [ $current_state = $STATE_MOPIDY ] ; then
    if [ $lineInState = 'playing' ] ; then
      restartMopidy=true
      pause_Mopidy
      current_state=$STATE_LINE_IN
    elif [ $bluetoothState = 'playing' ] ; then
      restartMopidy=true
      pause_Mopidy
      current_state=$STATE_BT
    elif [ $mopidyState = 'paused' ] ; then
      restartMopidy=false
      current_state=$STATE_IDLE
    fi
                                                                       # line in
  elif [ $current_state = $STATE_LINE_IN ] ; then
    if [ $lineInState = 'paused' ] ; then
      if [ $restartMopidy = true ] ; then
        play_Mopidy
        current_state=$STATE_MOPIDY
      else
        current_state=$STATE_IDLE
      fi
    fi
                                                                            # BT
  elif [ $current_state = $STATE_BT ] ; then
    if [ $bluetoothState = 'paused' ] ; then
      if [ $restartMopidy = true ] ; then
        play_Mopidy
        current_state=$STATE_MOPIDY
      else
        current_state=$STATE_IDLE
      fi
    fi
  fi
                                                                   # store state
  mopidyPreviousState=$mopidyState
  lineInPreviousState=$lineInState
  bluetoothPreviousState=$bluetoothState
                                                            # wait for next loop
  sleep $loopPeriod;
done
