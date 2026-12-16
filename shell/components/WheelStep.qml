import QtQuick

// Mouse-wheel notches as whole steps, for scroll-to-adjust controls. A notch
// is 120 of angleDelta; touchpads send less at a time, so the rest is kept
// until it adds up to a notch.
//
//   WheelStep { onStepped: steps => Audio.changeVolume(steps * 0.05) }
//
// steps: +up / -down, all the notches of one event together (a fast scroll
// moves the value once, by the whole amount, not once per notch).
WheelHandler {
    id: wheel

    property real accum: 0
    signal stepped(int steps)

    acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
    onWheel: event => {
        accum += event.angleDelta.y;
        const steps = Math.trunc(accum / 120);
        if (steps === 0) return;
        accum -= steps * 120;
        wheel.stepped(steps);
    }
}
