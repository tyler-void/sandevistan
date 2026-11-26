# sdv_stall summary: Temp

Dumps: 11 of 11 (frames 21 to 40 ms). Main-thread samples in total: 53.



## All stalls together (main thread)

| main thread: engine call site (innermost exe frames, inner < outer) | share |
|---|---:|
| fn#1883184116 < fn#464065332 < fn#765864632 | 52.8 % |
| fn#804916828 < fn#3397782418 < fn#3649178469 | 7.5 % |
| fn#1307381580 < fn#2195398410 < fn#1883184116 | 3.8 % |
| fn#2195398410 < fn#1883184116 < fn#464065332 | 3.8 % |
| fn#1076563356 < fn#1289231604 < fn#570235691 | 1.9 % |
| fn#3998820937 | 1.9 % |
| CommandListContext_FlushPendingBarriers [sdk] < fn#1386680029 < fn#1939541892 | 1.9 % |
| fn#2627478749 < fn#1696545901 < fn#3228580015 | 1.9 % |
| fn#688856616 < job::Builder::Builder < fn#763766645 | 1.9 % |
| fn#3487632142 < fn#293352607 < fn#3561570961 | 1.9 % |
| fn#3257013849 < fn#2642090437 < fn#3614256702 | 1.9 % |
| fn#3282045784 < fn#1460291967 < fn#1292244016 | 1.9 % |
| fn#2142246099 < fn#413668870 < fn#3936890708 | 1.9 % |
| red::memory::DefaultAllocator::AllocateAligned < fn#3922795137 < rtti::ClassType::CreateObject | 1.9 % |

## All stalls together (worker threads): 88 busy samples of 450

- busy samples by thread kind: redDispatcher# 94 %, redIOWorker# 3 %, unnamed 1 %, cpal_wasapi_out 1 %

| worker engine call site (innermost exe frames, inner < outer) | share of busy samples |
|---|---:|
| fn#2246119540 < fn#225905956 < fn#225250418 | 18.2 % |
| fn#2106679385 < fn#3942344017 < fn#1842682851 | 9.1 % |
| fn#235542019 < fn#2794923480 < fn#2246119540 | 5.7 % |
| fn#146997900 < fn#749672700 < fn#1289231604 | 3.4 % |
| fn#369302329 < fn#2246119540 < fn#225905956 | 2.3 % |
| fn#3449239794 < fn#3629263545 < Allocator_CreateResource [sdk] | 2.3 % |
| fn#1472007794 < fn#2680625348 < fn#1212159944 | 2.3 % |
| fn#3220705738 < fn#591533693 < fn#3382781522 | 2.3 % |
| JobDispatcher_DispatchJob [sdk] < fn#3699196971 < fn#476720869 | 2.3 % |
| fn#296881534 < fn#90379021 < fn#3515814371 | 1.1 % |
| fn#1786657406 < fn#4131139908 < fn#3185261579 | 1.1 % |
| fn#97983895 < fn#1978863603 < fn#126955438 | 1.1 % |
| rtti::ClassType::FindProperty < rtti::ClassType::InitializeScriptDefaultValues < rtti::ClassType::CreateObject | 1.1 % |
| fn#471278980 < fn#3134263357 < fn#1695356206 | 1.1 % |
| fn#1188431730 < fn#2252802576 < fn#1707804825 | 1.1 % |
| fn#740754935 < fn#3478725413 < fn#3555333548 | 1.1 % |
| fn#108331561 < fn#722601355 < fn#856491619 | 1.1 % |
| fn#2627478749 < fn#2246119540 < fn#225905956 | 1.1 % |
| fn#4102297169 < fn#2689739597 < fn#2865175652 | 1.1 % |
| fn#3858698886 < fn#23729818 < JobQueue_SyncWait [sdk] | 1.1 % |
| fn#3089177100 < fn#2246119540 < fn#225905956 | 1.1 % |
|  | 1.1 % |
| fn#1393102645 < fn#3016759487 < fn#708455261 | 1.1 % |
| fn#1573327942 < fn#3593749659 < fn#2027556907 | 1.1 % |
| fn#2755532125 < fn#4095025221 < fn#3849988490 | 1.1 % |

| worker top of stack | share |
|---|---:|
| exe!fn#2246119540 | 13.6 % |
| ntdll.dll!NtReleaseSemaphore | 9.1 % |
| exe!fn#235542019 | 5.7 % |
| exe!fn#146997900 | 3.4 % |
| ntdll.dll!NtReadFile | 2.3 % |
| win32u.dll!NtGdiDdDDIWaitForSynchronizationObjectFromCpu | 2.3 % |
| exe!fn#3220705738 | 2.3 % |
| ucrtbase.dll!tan | 1.1 % |
| exe!fn#376507652 | 1.1 % |
| exe!fn#3745524320 | 1.1 % |
| exe!fn#870258633 | 1.1 % |
| exe!fn#4102297169 | 1.1 % |
| oo2ext_7_win64.dll+b688 | 1.1 % |
| exe!fn#1393102645 | 1.1 % |
| exe!fn#2298945334 | 1.1 % |
| exe!fn#108331561 | 1.1 % |
| exe!fn#3821614353 | 1.1 % |
| ntdll.dll!ZwFreeVirtualMemory | 1.1 % |
| exe!fn#3939311245 | 1.1 % |
| exe!fn#3227716428 | 1.1 % |
| exe!HandleSharedStorage::ReleaseWeak | 1.1 % |
| exe!fn#1441012561 | 1.1 % |
| exe!red::memory::DefaultAllocator::ReallocateAligned | 1.1 % |
| exe!fn#3858698886 | 1.1 % |
| exe!fn#1593773897 | 1.1 % |

| inclusive (share of samples whose stack contains it) | share |
|---|---:|
| RED4ext.dll!RED4ext_ResolveAddress | 100 % |
| exe!wWinMain | 100 % |
| ntdll.dll!RtlUserThreadStart | 100 % |
| exe!fn#804916828 | 100 % |
| KERNEL32.DLL!BaseThreadInitThunk | 100 % |
| exe!fn#3054898009 | 100 % |
| exe!fn#3397782418 | 100 % |
| exe!fn#3649178469 | 100 % |
| exe!fn#137435884 | 92.5 % |
| exe!fn#1875906465 | 92.5 % |
| exe!red::GameAppRunningState::OnTick | 92.5 % |
| exe!fn#2939883582 | 92.5 % |
| exe!fn#464065332 | 90.6 % |
| exe!fn#765864632 | 90.6 % |
| exe!fn#1883184116 | 90.6 % |
| exe!fn#4171895328 | 90.6 % |
| exe!fn#492311298 | 90.6 % |
| ntdll.dll!RtlQueryPerformanceCounter | 34 % |
| exe!fn#3645326429 | 30.2 % |
| USER32.dll!PeekMessageW | 18.9 % |
| exe!fn#2332431639 | 11.3 % |
| cyber_engine_tweaks.asi+1275f7 | 7.5 % |
| cyber_engine_tweaks.asi+127ab3 | 7.5 % |
| exe!fn#2195398410 | 7.5 % |
| cyber_engine_tweaks.asi+15385d | 7.5 % |

| top of stack (where the time is spent) | share |
|---|---:|
| ntdll.dll!RtlQueryPerformanceCounter | 34 % |
| USER32.dll!PeekMessageW | 15.1 % |
| D3D12Core.dll!D3D12GetInterface | 3.8 % |
| exe!fn#1307381580 | 3.8 % |
| exe!fn#2195398410 | 3.8 % |
| ntdll.dll!ZwYieldExecution | 3.8 % |
| exe!fn#2523604736 | 1.9 % |
| exe!fn#2954501443 | 1.9 % |
| exe!fn#2142246099 | 1.9 % |
| exe!fn#3282045784 | 1.9 % |
| exe!fn#2627478749 | 1.9 % |
| exe!fn#456529429 | 1.9 % |
| cyber_engine_tweaks.asi+1f4b | 1.9 % |
| exe!fn#3014144173 | 1.9 % |
| exe!fn#1076563356 | 1.9 % |
| exe!fn#3487632142 | 1.9 % |
| exe!fn#3286311774 | 1.9 % |
| exe!fn#688856616 | 1.9 % |
| PhysX3_x64.dll!??0ProjectionPlaneProperty@physx@@QEAA@XZ | 1.9 % |
| exe!red::memory::DefaultAllocator::AllocateAligned | 1.9 % |
| cyber_engine_tweaks.asi+4d5e | 1.9 % |
| cyber_engine_tweaks.asi+d3ffe | 1.9 % |
| exe!fn#3998820937 | 1.9 % |
| cyber_engine_tweaks.asi+551995 | 1.9 % |
| exe!fn#148374156 | 1.9 % |

- top-of-stack module share: ntdll.dll 38 %, exe 34 %, USER32.dll 15 %, D3D12Core.dll 4 %, cyber_engine_tweaks.asi+551995 2 %, PhysX3_x64.dll 2 %, cyber_engine_tweaks.asi+d3ffe 2 %, cyber_engine_tweaks.asi+1f4b 2 %, cyber_engine_tweaks.asi+4d5e 2 %
- CPU cycles by thread kind, all stalls: redDispatcher# 7843 Mcyc, MAIN 809 Mcyc, redIOWorker# 72 Mcyc, BinkAsy# 57 Mcyc, unnamed 41 Mcyc, cpal_wasapi_out 19 Mcyc, GamepadObserver 5 Mcyc, Bink IO 4 Mcyc, audioware 4 Mcyc, RawTcpNetworkThread 2 Mcyc, WatchdogThread 0 Mcyc
