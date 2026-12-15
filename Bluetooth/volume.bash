#!/usr/bin/bash

# ------------------------------------------------------------------------------
# Constants
#
INDENT='  '

# ------------------------------------------------------------------------------
# Player
#
player=`bluetoothctl transport.list | sed 's/Transport //'`
if [ -z $player ] ; then
  echo 'No BT player found.'
  exit
fi

# ------------------------------------------------------------------------------
# Command line arguments
#
                                                                # default values
volume=''
verbose=false
                                                             # specify arguments
arguments='p:vh'
declare -A longArguments
longArguments=(["p"]="player" ["v"]="verbose")
                                                             # show script usage
usage() {
  echo "Usage: $(basename "$0") [-s|--server server] [-|--port port] [-v|--verbose] volume" 1>&2
  echo "${INDENT}volume can be:" 1>&2
  echo "${INDENT}${INDENT}- a number between 0 and 100" 1>&2
  echo "${INDENT}${INDENT}- mute" 1>&2
  echo "${INDENT}${INDENT}- unmute" 1>&2
  echo "${INDENT}if it is not provided, the script queries the volume" 1>&2
  exit
}
                                                        # replace long arguments
if [ $# -gt 0 ] ; then
  for index in $(eval echo "{1..${#}}") ; do
    for argument in "${!longArguments[@]}" ; do
      if [ ${!index} = "--${longArguments[$argument]}" ] ; then
        set -- "${@:1:((index - 1))}" "-$argument" "${@:((index + 1)):${#}}"
      fi
    done
  done
fi
                                                               # parse arguments
while getopts ${arguments} option; do
  case ${option} in
    p) player="$OPTARG" ;;
    v) verbose=true ;;
    h) usage ;;
    ?) usage
  esac
done
shift $((OPTIND-1))

if [ -n "$1" ] ; then
  volume=$1
fi
volume=${volume,,}


# ------------------------------------------------------------------------------
# Main script
#
                                                                    # get volume
if [ -z "$volume" ] ; then
  if [ $verbose = 'true' ] ; then
    echo 'Getting volume'
  fi
  volume=`bluetoothctl transport.volume $player | sed 's/.*(//' | sed 's/).*//'`
  volumePercent=`echo "scale=1; $volume*100/127" | bc`
  volumeDB=`echo "db=20*l($volume/127)/l(10); scale=2; (db-0.005)/1" | bc -l`
  if [ $verbose = 'true' ] ; then
    echo "${INDENT}volume is $volume/127 ($volumePercent%, $volumeDB dB)"
  else
    echo $volume
  fi
                                                                     # get state
elif [ $volume = 'state' ] ; then
  if [ $verbose = 'true' ] ; then
    echo 'Getting state'
  fi
  state=`bluetoothctl player.show | grep Status | sed 's/.*: //'`
  if [ $verbose = 'true' ] ; then
    echo -n "${INDENT}current state is : "
  fi
  echo $state
                                                                        # volume
  else
    if [[ $volume == *% ]] ; then
      volume=`echo "scale=0; ${volume::-1}*127/100" | bc`
    elif [[ $volume == *db ]] ; then
      # 10^d = e^(ln(10)*b)
      volume=`echo "e(l(10)*(-${volume::-2}/20))*127" | bc -l`
      volume=`echo "($volume+0.5)/1" | bc`
    fi
    volumePercent=`echo "scale=1; $volume*100/127" | bc`
    if [ $verbose = 'true' ] ; then
      echo "Setting volume to $volume/127 ($volumePercent%)"
    fi
    bluetoothctl transport.volume $player $volume >/dev/null
fi
