import QtQuick

WheelHandler {
    id: wheel
    property real accum: 0
    signal stepped(int step)
    acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
    onWheel: event => {
        accum += event.angleDelta.y;
        while (Math.abs(accum) >= 120) {
            wheel.stepped(accum > 0 ? 1 : -1);
            accum -= accum > 0 ? 120 : -120;
        }
    }
}
