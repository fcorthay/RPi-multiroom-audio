#!/usr/bin/env python3
"""BlueZ agent: accepts pairing without confirmation, authorizes services
(A2DP) and marks every device as Trusted. Capability: NoInputNoOutput."""

import dbus
import dbus.service
import dbus.mainloop.glib
from gi.repository import GLib

BUS = "org.bluez"
AGENT_IFACE = "org.bluez.Agent1"
MANAGER_IFACE = "org.bluez.AgentManager1"
DEVICE_IFACE = "org.bluez.Device1"
PROPS_IFACE = "org.freedesktop.DBus.Properties"
AGENT_PATH = "/fab/autotrust_agent"
CAPABILITY = "NoInputNoOutput"


def trust(device_path):
    try:
        bus = dbus.SystemBus()
        props = dbus.Interface(bus.get_object(BUS, device_path), PROPS_IFACE)
        if not props.Get(DEVICE_IFACE, "Trusted"):
            props.Set(DEVICE_IFACE, "Trusted", dbus.Boolean(True))
            print(f"Trusted {device_path}", flush=True)
    except Exception as exc:  # never let a failure block pairing
        print(f"Could not trust {device_path}: {exc}", flush=True)


class Agent(dbus.service.Object):
    @dbus.service.method(AGENT_IFACE, in_signature="", out_signature="")
    def Release(self):
        print("Agent released", flush=True)

    @dbus.service.method(AGENT_IFACE, in_signature="os", out_signature="")
    def AuthorizeService(self, device, uuid):
        trust(device)

    @dbus.service.method(AGENT_IFACE, in_signature="o", out_signature="s")
    def RequestPinCode(self, device):
        trust(device)
        return "0000"

    @dbus.service.method(AGENT_IFACE, in_signature="o", out_signature="u")
    def RequestPasskey(self, device):
        trust(device)
        return dbus.UInt32(0)

    @dbus.service.method(AGENT_IFACE, in_signature="ouq", out_signature="")
    def DisplayPasskey(self, device, passkey, entered):
        pass

    @dbus.service.method(AGENT_IFACE, in_signature="os", out_signature="")
    def DisplayPinCode(self, device, pincode):
        pass

    @dbus.service.method(AGENT_IFACE, in_signature="ou", out_signature="")
    def RequestConfirmation(self, device, passkey):
        trust(device)

    @dbus.service.method(AGENT_IFACE, in_signature="o", out_signature="")
    def RequestAuthorization(self, device):
        trust(device)

    @dbus.service.method(AGENT_IFACE, in_signature="", out_signature="")
    def Cancel(self):
        pass


def main():
    dbus.mainloop.glib.DBusGMainLoop(set_as_default=True)
    bus = dbus.SystemBus()
    Agent(bus, AGENT_PATH)
    manager = dbus.Interface(bus.get_object(BUS, "/org/bluez"), MANAGER_IFACE)
    manager.RegisterAgent(AGENT_PATH, CAPABILITY)
    manager.RequestDefaultAgent(AGENT_PATH)
    print("Auto-trust agent registered", flush=True)
    GLib.MainLoop().run()


if __name__ == "__main__":
    main()
