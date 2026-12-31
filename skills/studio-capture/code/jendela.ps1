# Menangkap jendela Studio apa adanya, termasuk BillboardGui. -Id: PID Studio, -Ke: berkas PNG tujuan.
param([int]$Id,[string]$Ke)
Add-Type -AssemblyName System.Drawing
Add-Type @'
using System;using System.Runtime.InteropServices;
public class W{[DllImport("user32.dll")]public static extern bool PrintWindow(IntPtr h,IntPtr dc,uint f);
[DllImport("user32.dll")]public static extern bool GetWindowRect(IntPtr h,out R r);[DllImport("user32.dll")]public static extern bool SetProcessDPIAware();public struct R{public int L,T,Rr,B;}}
'@
[void][W]::SetProcessDPIAware()
$h=(Get-Process -Id $Id).MainWindowHandle; $r=New-Object W+R; [void][W]::GetWindowRect($h,[ref]$r)
$b=New-Object Drawing.Bitmap(($r.Rr-$r.L),($r.B-$r.T)); $g=[Drawing.Graphics]::FromImage($b); $dc=$g.GetHdc(); $ok=[W]::PrintWindow($h,$dc,2); $g.ReleaseHdc($dc); $b.Save($Ke); "$ok $($b.Width)x$($b.Height)"
