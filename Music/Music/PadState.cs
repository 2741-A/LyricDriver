using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.Runtime.InteropServices;
using System.Text;
using System.Threading;

namespace LyricDriverPadState
{
    internal static class Program
    {
        private static readonly string BaseDir = AppDomain.CurrentDomain.BaseDirectory;
        private static readonly string StatePath = Path.Combine(BaseDir, "PadState.txt");

        [STAThread]
        private static void Main()
        {
            bool created;
            using (var mutex = new Mutex(true, "Local\\LyricDriverPadState", out created))
            {
                if (!created)
                    return;

                while (GameRunning())
                {
                    try
                    {
                        var state = ReadState();
                        var text = DateTimeOffset.UtcNow.ToUnixTimeSeconds().ToString() + "|" + state;
                        File.WriteAllText(StatePath, text, Encoding.ASCII);
                    }
                    catch
                    {
                    }
                    Thread.Sleep(16);
                }

                try
                {
                    File.WriteAllText(StatePath, "0|", Encoding.ASCII);
                }
                catch
                {
                }
            }
        }

        private static bool GameRunning()
        {
            try
            {
                return Process.GetProcessesByName("PBZ").Length > 0 ||
                       Process.GetProcessesByName("PBZ-Win64-Shipping").Length > 0;
            }
            catch
            {
                return true;
            }
        }

        private static string ReadState()
        {
            var names = new List<string>();
            for (uint i = 0; i < 4; i++)
            {
                XINPUT_STATE state;
                if (!TryGetPad(i, out state))
                    continue;
                AddButtons(names, state.Gamepad.wButtons);
                if (state.Gamepad.bLeftTrigger >= TriggerThreshold)
                    names.Add("Gamepad_LeftTrigger");
                if (state.Gamepad.bRightTrigger >= TriggerThreshold)
                    names.Add("Gamepad_RightTrigger");
            }
            return string.Join(" ", names.ToArray());
        }

        private static void AddButtons(List<string> names, ushort buttons)
        {
            if ((buttons & XINPUT_GAMEPAD_A) != 0) names.Add("Gamepad_FaceButton_Bottom");
            if ((buttons & XINPUT_GAMEPAD_B) != 0) names.Add("Gamepad_FaceButton_Right");
            if ((buttons & XINPUT_GAMEPAD_X) != 0) names.Add("Gamepad_FaceButton_Left");
            if ((buttons & XINPUT_GAMEPAD_Y) != 0) names.Add("Gamepad_FaceButton_Top");
            if ((buttons & XINPUT_GAMEPAD_LEFT_SHOULDER) != 0) names.Add("Gamepad_LeftShoulder");
            if ((buttons & XINPUT_GAMEPAD_RIGHT_SHOULDER) != 0) names.Add("Gamepad_RightShoulder");
            if ((buttons & XINPUT_GAMEPAD_LEFT_THUMB) != 0) names.Add("Gamepad_LeftThumbstick");
            if ((buttons & XINPUT_GAMEPAD_RIGHT_THUMB) != 0) names.Add("Gamepad_RightThumbstick");
            if ((buttons & XINPUT_GAMEPAD_DPAD_UP) != 0) names.Add("Gamepad_DPad_Up");
            if ((buttons & XINPUT_GAMEPAD_DPAD_DOWN) != 0) names.Add("Gamepad_DPad_Down");
            if ((buttons & XINPUT_GAMEPAD_DPAD_LEFT) != 0) names.Add("Gamepad_DPad_Left");
            if ((buttons & XINPUT_GAMEPAD_DPAD_RIGHT) != 0) names.Add("Gamepad_DPad_Right");
            if ((buttons & XINPUT_GAMEPAD_BACK) != 0) names.Add("Gamepad_Special_Left");
            if ((buttons & XINPUT_GAMEPAD_START) != 0) names.Add("Gamepad_Special_Right");
        }

        private static bool TryGetPad(uint index, out XINPUT_STATE state)
        {
            state = default(XINPUT_STATE);
            try
            {
                return XInputGetState(index, ref state) == 0;
            }
            catch
            {
                return false;
            }
        }

        private const ushort XINPUT_GAMEPAD_DPAD_UP = 0x0001;
        private const ushort XINPUT_GAMEPAD_DPAD_DOWN = 0x0002;
        private const ushort XINPUT_GAMEPAD_DPAD_LEFT = 0x0004;
        private const ushort XINPUT_GAMEPAD_DPAD_RIGHT = 0x0008;
        private const ushort XINPUT_GAMEPAD_START = 0x0010;
        private const ushort XINPUT_GAMEPAD_BACK = 0x0020;
        private const ushort XINPUT_GAMEPAD_LEFT_THUMB = 0x0040;
        private const ushort XINPUT_GAMEPAD_RIGHT_THUMB = 0x0080;
        private const ushort XINPUT_GAMEPAD_LEFT_SHOULDER = 0x0100;
        private const ushort XINPUT_GAMEPAD_RIGHT_SHOULDER = 0x0200;
        private const ushort XINPUT_GAMEPAD_A = 0x1000;
        private const ushort XINPUT_GAMEPAD_B = 0x2000;
        private const ushort XINPUT_GAMEPAD_X = 0x4000;
        private const ushort XINPUT_GAMEPAD_Y = 0x8000;
        private const byte TriggerThreshold = 64;

        [DllImport("xinput1_4.dll", EntryPoint = "XInputGetState", CallingConvention = CallingConvention.Winapi)]
        private static extern uint XInputGetState(uint dwUserIndex, ref XINPUT_STATE pState);

        [StructLayout(LayoutKind.Sequential)]
        internal struct XINPUT_GAMEPAD
        {
            public ushort wButtons;
            public byte bLeftTrigger;
            public byte bRightTrigger;
            public short sThumbLX;
            public short sThumbLY;
            public short sThumbRX;
            public short sThumbRY;
        }

        [StructLayout(LayoutKind.Sequential)]
        internal struct XINPUT_STATE
        {
            public uint dwPacketNumber;
            public XINPUT_GAMEPAD Gamepad;
        }
    }
}
