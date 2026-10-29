#!/usr/bin/bash

AUDIO_BASE_DIR=$(dirname $(dirname $0))
source $AUDIO_BASE_DIR/configuration.bash

KNOWN_PROCESS_NAMES=(
  'mopidy' 'alsaloop' 'bluealsa-aplay'
  'snapserver' 'snapclient'
  'camilladsp'
)

INDENT='  '
PRINT_FORMAT="$INDENT%-20s -> %-14s -> %-20s"

# ------------------------------------------------------------------------------
# Main script
#
                                 # Ensure the script is run with root privileges
if [ "$EUID" -ne 0 ] ; then
  echo "This script has to be run with sudo privileges."
  exit 1
fi
                                                            # build process list
processList=()
echo 'Finding processes using ALSA libraries'
for mapsFile in /proc/[0-9]*/maps; do
  pid=$(echo "$mapsFile" | awk -F'/' '{print $3}')
  processId=$(ps -p "$pid" -o comm= 2>/dev/null)
  processId="$pid/$processId"
  if grep -E -q "libasound|alsa-dmix|/dev/shm/" "$mapsFile" ; then
    if ! [[ ${processList[*]} =~ $processId ]] ; then
      echo "$INDENT$processId"
      processList+=($processId)
    fi
  fi
done
echo
                                                  # build sources and sinks list
echo 'Building sources and sinks list'
processListDevices=()
for processId in ${processList[@]} ; do
  source=''
  sink=''
  pid=${processId%/*}
  command=`ps ax | grep -v grep | grep $pid`
  if [[ $processId == */mopidy ]] ; then
    source='files'
    sink=`$AUDIO_BASE_DIR/Mopidy/mopidySink.bash`
  elif [[ $processId == */snapserver ]] ; then
    source=`$AUDIO_BASE_DIR/Snapcast/serverSource.bash`
    sink='Ethernet'
  elif [[ $processId == */snapclient ]] ; then
    source=`$AUDIO_BASE_DIR/Snapcast/clientSource.bash`
    source="Ethernet:${source%.local}"
    sink=`$AUDIO_BASE_DIR/Snapcast/clientSink.bash`
  elif [[ $processId == */camilladsp ]] ; then
    source=`$CAMILLA_DIR/Scripts/camillaSource.bash -c $CAMILLA_CONFIGURATION_FILE`
    sink=`$CAMILLA_DIR/Scripts/camillaSink.bash -c $CAMILLA_CONFIGURATION_FILE`
  elif [[ $processId == */alsaloop ]] ; then
    source=`echo $command | sed 's/.*-C *//'`
    source=`echo $source | sed 's/ .*//'`
    sink=`echo $command | sed 's/.*-P *//'`
    sink=`echo $sink | sed 's/ .*//'`
  elif [[ $processId == */bluealsa-aplay ]] ; then
    source='Bluetooth'
    sink=`echo $command | sed 's/.*-D //'`
    sink=`echo $sink | sed 's/ .*//'`
  fi
  if [ -n "$source" ]; then
    processId="$processId/$source/$sink"
  fi
#  echo "$INDENT$processId"
  processListDevices+=($processId)
done
                                                             # sort process list
processListSorted=()
for processName in ${KNOWN_PROCESS_NAMES[@]} ; do
  for processId in ${processListDevices[@]} ; do
    name=`echo $processId | cut -d '/' -f 2`
    source=`echo $processId | cut -d '/' -f 3`
    sink=`echo $processId | cut -d '/' -f 4`
    if [[ $source == *Loopback ]] ; then
      source="$source(,1,0)"
    elif [[ $sink == *Loopback ]] ; then
      sink="$sink(,0,0)"
    fi
    if [[ $processName == $name ]] ; then
      processListSorted+=($processId)
      printf "$PRINT_FORMAT\n" $source $name $sink
    fi
  done
done

echo
