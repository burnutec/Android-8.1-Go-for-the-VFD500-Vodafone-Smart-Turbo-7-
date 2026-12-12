The VFD 500 , also known as Vodafone Smart Turbo 7.
Released in 2016.
Variants: VFD500/501/502.

- Specs:
- 5" 854x480 LCD.
- 8GB Storage. 
- 1GB RAM.
- MT6735M 4x1Ghz SOC.
- 4G Connection , Region dependent.
- 5Mpx Back & 2Mpx Front Cameras.
- Wifi 2.4GHz B/G/N.
- Bluetooth 4.0.
- AGPS.
- Accelerometer.
- 3.5mm Audio Jack.
- Removable 2000mAh battery.
- Customized Android 6.0.

Project Log:
* ( 2026.12.09. )
 - Works:
 - Screen + Touchscreen + Capacitive keys + Key Light.
 - Sound , Bluetooth , Wifi.
 - Battery Charging and Estimates
 - Back Camera , unusable with Stock Camera App. Open Camera can use it just fine.
 
 * (2026.12.10. )
 - Own TWRP recovery, installing zips.
 
 * (2026.12.12. )
  - Powered off charging.
  - Notification LED while system running and plugged in.
  - Flash - Torch.
  - Phone asks for PIN. 

* Doesn't work : 
 - Front Camera. ( not a huge loss here )
* Untested :
 - Unable to test since sim lock from a defunct oprator: 4G network,Call , Messages. 

Credits:
 - Kernel 3.18.79 base Nokia 1 HMD (MT6737M) V1.43E & Vendor (FRT-140A OST, Mali r18p0) adapted to the VFD500.
 - My own Phone's dump (done by burnutec): Vodafone v8FCU firmware (modem, stock settings reference)
 - LineageOS 15.1 ( Android 8.1 Go )
 - MediaTek / Nokia connectivity modules (CRC-adapted)
 - TeamWin for TWRP recovery.
 - WSL.   
Warning: DO NOT format these partitons: nvdata , nvram , protect1, protect2
