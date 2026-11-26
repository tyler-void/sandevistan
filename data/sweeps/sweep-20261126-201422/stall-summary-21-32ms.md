# sdv_stall summary: sweep-20261126-201422

Dumps: 343 of 400 (frames 21 to 32 ms). Main-thread samples in total: 1802.



## All stalls together (main thread)

| main thread: engine call site (innermost exe frames, inner < outer) | share |
|---|---:|
| fn#1883184116 < fn#464065332 < fn#765864632 | 42.1 % |
| fn#1883184116 < fn#464065332 < fn#137435884 | 9.1 % |
| fn#1883184116 < fn#488773460 < fn#3890358236 | 7.8 % |
| fn#2195398410 < fn#1883184116 < fn#464065332 | 4.2 % |
| fn#804916828 < fn#3397782418 < fn#3649178469 | 3.7 % |
| fn#1307381580 < fn#2195398410 < fn#1883184116 | 1.6 % |
| fn#3487308208 < fn#2195398410 < fn#1883184116 | 1 % |
| fn#3397782418 < fn#3649178469 < wWinMain | 0.9 % |
| fn#3715370023 < fn#1875906465 < fn#2939883582 | 0.9 % |
| fn#2097091942 < fn#3737196305 < fn#1138102041 | 0.7 % |
| fn#1705448473 < fn#1696011280 < fn#2440959140 | 0.7 % |
| fn#2541177799 < fn#1884624092 < fn#1841498206 | 0.7 % |
| fn#235542019 < fn#2794923480 < fn#3645326429 | 0.6 % |
| fn#4056026290 < fn#3493404676 < fn#3121353053 | 0.5 % |

## All stalls together (worker threads): 4235 busy samples of 17697

- busy samples by thread kind: redDispatcher# 91 %, D3D Background Thread # 6 %, redIOWorker# 1 %, unnamed 1 %, cpal_wasapi_out 0 %, GamepadObserver 0 %, audioware 0 %, GameModWorker 0 %

| worker engine call site (innermost exe frames, inner < outer) | share of busy samples |
|---|---:|
| fn#742131191 < fn#2711165267 < fn#3089177100 | 22.6 % |
| fn#2246119540 < fn#225905956 < fn#225250418 | 10.2 % |
|  | 7.3 % |
| fn#2106679385 < fn#3942344017 < fn#1842682851 | 4.3 % |
| fn#3449239794 < fn#3629263545 < Allocator_CreateResource [sdk] | 2.9 % |
| fn#369302329 < fn#2246119540 < fn#225905956 | 2.7 % |
| fn#235542019 < fn#2794923480 < fn#2246119540 | 2.1 % |
| fn#874133590 < fn#1693267381 < fn#1039865560 | 1.4 % |
| fn#1472007794 < fn#2680625348 < fn#1212159944 | 0.9 % |
| GpuApi::Present | 0.9 % |
| fn#1301483273 < fn#1248140025 < fn#296881534 | 0.6 % |
| fn#742131191 < fn#1818432457 < fn#1104092024 | 0.6 % |
| fn#101000790 < fn#1742082023 < fn#45157684 | 0.5 % |
| fn#296881534 < fn#90379021 < fn#3515814371 | 0.5 % |
| fn#2627478749 < JobDispatcher_DispatchJob [sdk] < fn#3159364042 | 0.5 % |
| JobDispatcher_DispatchJob [sdk] < fn#3159364042 < fn#3089177100 | 0.5 % |
| fn#146997900 < fn#749672700 < fn#1289231604 | 0.4 % |
| JobDispatcher_DispatchJob [sdk] < fn#2490505618 | 0.4 % |
| fn#1289231604 < fn#570235691 < fn#3824229726 | 0.4 % |
| fn#4056026290 < fn#2588612770 < fn#3089177100 | 0.4 % |
| fn#3231467667 < fn#2316837289 < fn#1978863603 | 0.3 % |
| fn#2541177799 < fn#1884624092 < fn#1841498206 | 0.3 % |
| fn#3478725413 < fn#3555333548 < fn#386078483 | 0.3 % |
| fn#1462903155 < fn#149368770 < fn#2332431639 | 0.3 % |
| fn#3549836352 < fn#1547251916 < fn#835590175 | 0.3 % |

| worker top of stack | share |
|---|---:|
| exe!fn#742131191 | 23.6 % |
| exe!fn#2246119540 | 8.5 % |
| ntdll.dll!NtReleaseSemaphore | 3.9 % |
| nvwgf2umx.dll!NVDEV_Thunk | 3.1 % |
| PhysX3_x64.dll!??0ProjectionPlaneProperty@physx@@QEAA@XZ | 3 % |
| nvgpucomp64.dll!destroyFinalizer | 2.3 % |
| exe!fn#235542019 | 2.1 % |
| win32u.dll!NtGdiDdDDIWaitForSynchronizationObjectFromCpu | 1.7 % |
| exe!fn#1301483273 | 1.7 % |
| exe!fn#4056026290 | 1.5 % |
| exe!fn#3858698886 | 1.2 % |
| ntdll.dll!RtlSizeHeap | 1 % |
| exe!fn#2627478749 | 1 % |
| win32u.dll!NtGdiDdDDICreateAllocation | 0.9 % |
| ntdll.dll!NtReadFile | 0.9 % |
| exe!fn#146997900 | 0.8 % |
| nvwgf2umx.dll!OpenAdapter10 | 0.7 % |
| nvgpucomp64.dll!nvGetCompilerInterface | 0.6 % |
| exe!fn#296881534 | 0.5 % |
| exe!red::memory::DefaultAllocator::ReallocateAligned | 0.5 % |
| win32u.dll!NtDxgkSubmitPresentToHwQueue | 0.5 % |
| ntdll.dll!NtAlpcSendWaitReceivePort | 0.4 % |
| ntdll.dll!RtlFreeHeap | 0.4 % |
| ArchiveXL.dll!Supports | 0.4 % |
| exe!fn#23729818 | 0.4 % |

| inclusive (share of samples whose stack contains it) | share |
|---|---:|
| exe!fn#3397782418 | 99.1 % |
| exe!wWinMain | 98.9 % |
| exe!fn#3649178469 | 98.9 % |
| exe!fn#3054898009 | 98.9 % |
| ntdll.dll!RtlUserThreadStart | 98.8 % |
| KERNEL32.DLL!BaseThreadInitThunk | 98.8 % |
| RED4ext.dll!RED4ext_ResolveAddress | 97.3 % |
| exe!fn#804916828 | 97.3 % |
| exe!fn#1875906465 | 93.5 % |
| exe!fn#2939883582 | 93.5 % |
| exe!red::GameAppRunningState::OnTick | 93.4 % |
| exe!fn#137435884 | 91.2 % |
| exe!fn#1883184116 | 84.8 % |
| exe!fn#4171895328 | 77.1 % |
| exe!fn#492311298 | 75.7 % |
| exe!fn#464065332 | 72.3 % |
| exe!fn#765864632 | 61.2 % |
| USER32.dll!PeekMessageW | 31 % |
| ntdll.dll!RtlQueryPerformanceCounter | 24.1 % |
| exe!fn#3645326429 | 18.6 % |
| ntdll.dll!ZwYieldExecution | 18.1 % |
| exe!fn#3890358236 | 13.7 % |
| exe!fn#488773460 | 12.5 % |
| exe!fn#2332431639 | 8 % |
| exe!fn#2195398410 | 7.2 % |

| top of stack (where the time is spent) | share |
|---|---:|
| ntdll.dll!RtlQueryPerformanceCounter | 24.1 % |
| ntdll.dll!ZwYieldExecution | 18.1 % |
| USER32.dll!PeekMessageW | 11.1 % |
| exe!fn#1883184116 | 5 % |
| exe!fn#2195398410 | 4.5 % |
| exe!fn#1307381580 | 1.6 % |
| exe!fn#4056026290 | 1.1 % |
| exe!fn#3487308208 | 1 % |
| win32u.dll!NtUserPeekMessage | 0.9 % |
| ntdll.dll!ZwDelayExecution | 0.8 % |
| exe!fn#1301483273 | 0.7 % |
| KERNEL32.DLL!QueryPerformanceCounter | 0.7 % |
| exe!fn#2541177799 | 0.7 % |
| exe!fn#235542019 | 0.6 % |
| PhysX3_x64.dll!??0ProjectionPlaneProperty@physx@@QEAA@XZ | 0.6 % |
| ntdll.dll!RtlSizeHeap | 0.6 % |
| win32u.dll!NtUserMsgWaitForMultipleObjectsEx | 0.5 % |
| nvwgf2umx.dll!OpenAdapter12 | 0.5 % |
| exe!fn#3014144173 | 0.4 % |
| nvwgf2umx.dll!NVENCODEAPI_Thunk | 0.4 % |
| exe!fn#3709864818 | 0.4 % |
| exe!fn#2232555843 | 0.4 % |
| ntdll.dll!NtReleaseSemaphore | 0.3 % |
| win32u.dll!NtUserSetCursor | 0.3 % |
| exe!fn#3858698886 | 0.3 % |

- top-of-stack module share: ntdll.dll 45 %, exe 34 %, USER32.dll 11 %, win32u.dll 3 %, nvwgf2umx.dll 1 %, KERNEL32.DLL 1 %, PhysX3_x64.dll 1 %, ? 0 %, cyber_engine_tweaks.asi+55e1d5 0 %, cyber_engine_tweaks.asi+54dd8a 0 %, D3D12Core.dll 0 %, cyber_engine_tweaks.asi+550d63 0 %, cyber_engine_tweaks.asi+54de64 0 %, cyber_engine_tweaks.asi+550b75 0 %, cyber_engine_tweaks.asi+55e628 0 %, cyber_engine_tweaks.asi+17de58 0 %, ArchiveXL.dll 0 %, cyber_engine_tweaks.asi+cc2cf 0 %, nvwgf2umx.dll+11e4c7 0 %, cyber_engine_tweaks.asi+55e5e0 0 %, cyber_engine_tweaks.asi+550b24 0 %, cyber_engine_tweaks.asi+8eed0 0 %, cyber_engine_tweaks.asi+cfaf6 0 %, cyber_engine_tweaks.asi+d3ffe 0 %, cyber_engine_tweaks.asi+5a173d 0 %, cyber_engine_tweaks.asi+c5ffe 0 %, cyber_engine_tweaks.asi+55ca30 0 %, cyber_engine_tweaks.asi+1f4b 0 %, cyber_engine_tweaks.asi+38d860 0 %, cyber_engine_tweaks.asi+551995 0 %, cyber_engine_tweaks.asi+55e618 0 %, PhysX3Common_x64.dll 0 %, cyber_engine_tweaks.asi+55199a 0 %, cyber_engine_tweaks.asi+55caa9 0 %, D3D12Core.dll+104b5 0 %, cyber_engine_tweaks.asi+e95ff 0 %, cyber_engine_tweaks.asi+91520 0 %, KERNELBASE.dll 0 %, cyber_engine_tweaks.asi+552cd4 0 %, cyber_engine_tweaks.asi+1165b1 0 %, nvwgf2umx.dll+f6baf 0 %, cyber_engine_tweaks.asi+ae52a 0 %, cyber_engine_tweaks.asi+5549d3 0 %, cyber_engine_tweaks.asi+3ae1f0 0 %, D3D12Core.dll+73239 0 %, cyber_engine_tweaks.asi+54e2b4 0 %, cyber_engine_tweaks.asi+d1653 0 %, cyber_engine_tweaks.asi+27d6 0 %, cyber_engine_tweaks.asi+54ddb8 0 %, cyber_engine_tweaks.asi+552db7 0 %, cyber_engine_tweaks.asi+cf420 0 %, cyber_engine_tweaks.asi+551730 0 %, sl.interposer.dll 0 %, cyber_engine_tweaks.asi+552da4 0 %, combase.dll 0 %, d3d12.dll 0 %, cyber_engine_tweaks.asi+4d5e 0 %, D3D12Core.dll+10494 0 %, cyber_engine_tweaks.asi+ae5a7 0 %, cyber_engine_tweaks.asi+fcf1a 0 %, cyber_engine_tweaks.asi+e9642 0 %, cyber_engine_tweaks.asi+3ac8ed 0 %, cyber_engine_tweaks.asi+75c6 0 %, cyber_engine_tweaks.asi+b0587 0 %, cyber_engine_tweaks.asi+55e192 0 %, cyber_engine_tweaks.asi+54dda2 0 %, cyber_engine_tweaks.asi+1ccb 0 %
- CPU cycles by thread kind, all stalls: redDispatcher# 317297 Mcyc, MAIN 22544 Mcyc, D3D Background Thread # 7688 Mcyc, unnamed 2037 Mcyc, redIOWorker# 2028 Mcyc, cpal_wasapi_out 754 Mcyc, BinkAsy# 331 Mcyc, GamepadObserver 246 Mcyc, audioware 153 Mcyc, RawTcpNetworkThread 127 Mcyc, GameModWorker 40 Mcyc, WatchdogThread 15 Mcyc
