#!/usr/bin/env python3
import os
import sys
import math
import argparse
from camilladsp import CamillaClient

# ------------------------------------------------------------------------------
# Constants
#
INDENT = 2*' '

# ------------------------------------------------------------------------------
# command line arguments
#
                                                             # specify arguments
parser = argparse.ArgumentParser(
  description='control audio stream volume'
)
                                                                        # volume
parser.add_argument(
    'command', nargs='?', default=0,
    help = 'volume command'
)
                                                                  # machine name
parser.add_argument(
    '-m', '--machine', default='127.0.0.1',
    help = 'server name'
)
                                                                  # control port
parser.add_argument(
    '-p', '--port', default=5007,
    help = 'CamillaDSP control port'
)
                                                                # verbose output
parser.add_argument(
    '-v', '--verbose', action='store_true',
    help = 'Verbose display'
)
                                                             # process arguments
parser_arguments = parser.parse_args()

command = parser_arguments.command
audio_streamer_host = parser_arguments.machine
audio_streamer_port = parser_arguments.port
verbose = parser_arguments.verbose
                                                                 # empty command
if not command:
    command = 'state'
command = command.lower()
                                                                  # volume value
volume_dB = 100
if command.endswith('db') :
    volume_dB = -float(command[:-2])
elif command.endswith('%') :
    volume_dB = 20*math.log10(float(command[:-1])/100)
elif command.replace('.','',1).isnumeric() :
    volume_dB = 20*math.log10(float(command)/100)

# ------------------------------------------------------------------------------
# Main
#
cdsp = CamillaClient(audio_streamer_host, audio_streamer_port)
cdsp.connect()
main_volume = cdsp.volume.main_volume()
muted = cdsp.volume.main_mute()
RMS_levels = cdsp.levels.capture_rms()
RMS_level = sum(RMS_levels)/len(RMS_levels)
                                                                # volume command
if volume_dB < 100 :
    if verbose :
        print("setting volume to %.2f dB" % volume_dB)
    cdsp.volume.set_main_volume(volume_dB)
                                                                  # mute command
elif command == 'mute' :
    if verbose :
        print('muting audio')
    cdsp.volume.set_main_mute(True)
                                                                # unmute command
elif command == 'unmute' :
    if verbose :
        print('unmuting audio')
    cdsp.volume.set_main_mute(False)
                                                            # main volume status
elif command == 'main' :
    if verbose :
        print("main volume is %.2f dB" % main_volume)
    else :
        print("%.2f" % main_volume)
                                                                 # level command
elif command == 'level' :
    if verbose :
        print("mean audio level is %.2f dB" % RMS_level)
        if muted :
            print('audio is muted')
    else :
        print("%.2f" % RMS_level)
                                                                  # state status
elif command == 'state' :
    state = "%s" % cdsp.general.state()
    state = state.split('.')[-1].lower()
    if verbose :
        print("audio streamer is %s" % state)
        print("main volume is %.2f dB" % main_volume)
        if muted :
            print('audio is muted')
        else :
            print("mean audio level is %.2f dB" % RMS_level)
    else :
        print(state)
                                                               # unknown command
else :
    if verbose :
        print("\"%s\" is an unknown command" % command)
    else :
        print('unknown command')
