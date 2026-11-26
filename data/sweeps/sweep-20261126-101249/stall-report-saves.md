# sdv_stall report: stall

Dumps: 5 of 5 (frames >= 0 ms). Main-thread samples in total: 490.

## stall_1795662858206_137.txt: 137.2 ms frame, 101 main-thread samples, 574 other-thread samples

- marks: -3561.048 ms: end save_00_none; -56.941 ms: request save_01_forced

| main thread, inclusive | share | | top of stack | share |
|---|---:|---|---|---:|
| KERNEL32.DLL!BaseThreadInitThunk | 99 % | | ntdll.dll!RtlQueryPerformanceCounter | 45 % |
| exe!fn#3397782418 | 99 % | | USER32.dll!PeekMessageW | 15 % |
| exe!red::GameAppRunningState::OnTick | 99 % | | ntdll.dll!ZwYieldExecution | 12 % |
| exe!fn#804916828 | 99 % | | exe!fn#1883184116 | 7 % |
| exe!fn#3054898009 | 99 % | | exe!fn#1301483273 | 5 % |
| exe!wWinMain | 99 % | | exe!fn#2195398410 | 4 % |
| exe!fn#1875906465 | 99 % | | exe!fn#1307381580 | 3 % |
| ntdll.dll!RtlUserThreadStart | 99 % | | KERNEL32.DLL!QueryPerformanceCounter | 2 % |
| exe!fn#3649178469 | 99 % | | exe!red::memory::DefaultAllocator::Free | 1 % |
| exe!fn#2939883582 | 99 % | | exe!fn#2552504311 | 1 % |
| RED4ext.dll!RED4ext_ResolveAddress | 99 % | | exe!fn#1509364729 | 1 % |
| exe!fn#1883184116 | 98 % | | exe!fn#1259023687 | 1 % |
| exe!fn#137435884 | 98 % | | ntdll.dll!NtWaitForAlertByThreadId | 1 % |
| exe!fn#1952002048 | 90 % | | exe!fn#1592407501 | 1 % |
| exe!fn#310786660 | 90 % | | exe!fn#3462662974 | 1 % |

- busiest threads in the frame (CPU cycles, window 146.012 ms): MAIN tid 37488 310 Mcyc, redDispatcher14 204 Mcyc, redDispatcher8 160 Mcyc, redDispatcher6 116 Mcyc, redDispatcher1 91 Mcyc, redDispatcher7 75 Mcyc, redDispatcher12 75 Mcyc, redDispatcher15 73 Mcyc
- other threads, functions in the top 12 frames of their samples: KERNEL32.DLL!BaseThreadInitThunk (552), ntdll.dll!RtlUserThreadStart (530), exe!fn#225905956 (311), exe!fn#225250418 (306), KERNELBASE.dll!WaitForSingleObjectEx (298), ntdll.dll!NtWaitForSingleObject (298), exe!fn#2246119540 (266), KERNELBASE.dll!SleepEx (110), ntdll.dll!RtlDelayExecution (110), ntdll.dll!ZwDelayExecution (110)

| main thread: engine call site (innermost exe frames, inner < outer) | share |
|---|---:|
| fn#1883184116 < fn#488773460 < fn#2463049284 | 76 % |
| fn#1883184116 < fn#464065332 < fn#765864632 | 4 % |
| fn#1301483273 < fn#1248140025 < fn#1411721634 | 4 % |
| fn#2195398410 < fn#1883184116 < fn#488773460 | 4 % |
| fn#1307381580 < fn#2195398410 < fn#1883184116 | 3 % |
| fn#208671428 < fn#3839365846 < fn#3552512948 | 1 % |
| fn#1259023687 < fn#382872790 < fn#2315266989 | 1 % |
| fn#1282739968 < fn#2090212533 < fn#1404314253 | 1 % |

- other threads: 33 of 574 samples busy (not in a wait/sleep/yield)
- busy samples by top-of-stack module: exe 85 %, ntdll.dll 12 %, audioware.dll 3 %

| redDispatcher14 (204 Mcyc; 12 busy samples, 68 to 137 ms): engine call site | share |
|---|---:|
| fn#1336149986 < fn#470287526 < fn#1174429230 | 25 % |
| fn#2585397716 < fn#1130499695 < fn#1176637082 | 8 % |
| fn#757800777 < fn#4100004655 < fn#3205502584 | 8 % |
| fn#3320254931 < fn#2878476560 < fn#3358724626 | 8 % |
| fn#748422632 < fn#1336149986 < fn#470287526 | 8 % |
| gamePersistencySystem::OnGameSave < fn#978130649 < fn#3944228526 | 8 % |
| top of stack: exe!fn#1336149986 25 %, exe!fn#3320254931 8 %, exe!fn#2585397716 8 %, ntdll.dll!NtReleaseSemaphore 8 %, exe!fn#1443104784 8 % | |

| redDispatcher8 (160 Mcyc; 6 busy samples, 36 to 62 ms): engine call site | share |
|---|---:|
| fn#3634763019 < fn#3358724626 < fn#1157577262 | 17 % |
| fn#3412136321 < fn#3561957664 < fn#2569213712 | 17 % |
| fn#2091259703 < fn#3634763019 < fn#3358724626 | 17 % |
| fn#2569213712 < fn#3634763019 < fn#3358724626 | 17 % |
| fn#1384845006 < fn#2091259703 < fn#3634763019 | 17 % |
| fn#3412136321 < fn#3681758126 < fn#2091259703 | 17 % |
| top of stack: exe!fn#3412136321 33 %, exe!fn#1384845006 17 %, exe!fn#3634763019 17 %, exe!fn#2091259703 17 %, exe!fn#2569213712 17 % | |

| redDispatcher6 (116 Mcyc; 3 busy samples, 36 to 137 ms): engine call site | share |
|---|---:|
| fn#2246119540 < fn#225905956 < fn#225250418 | 33 % |
| fn#2532976587 < fn#35857444 < fn#3288805117 | 33 % |
| fn#2623411529 < fn#3288805117 < fn#35857444 | 33 % |
| top of stack: exe!fn#2532976587 33 %, exe!fn#2246119540 33 %, exe!fn#2623411529 33 % | |

## stall_1795662899211_146.txt: 145.6 ms frame, 105 main-thread samples, 603 other-thread samples

- marks: -3547.463 ms: end save_02_normal; -36.117 ms: request save_03_forced

| main thread, inclusive | share | | top of stack | share |
|---|---:|---|---|---:|
| exe!fn#804916828 | 100 % | | ntdll.dll!RtlQueryPerformanceCounter | 48 % |
| exe!fn#1875906465 | 100 % | | USER32.dll!PeekMessageW | 12 % |
| RED4ext.dll!RED4ext_ResolveAddress | 100 % | | ntdll.dll!ZwYieldExecution | 10 % |
| exe!fn#3397782418 | 100 % | | exe!fn#1307381580 | 6 % |
| exe!red::GameAppRunningState::OnTick | 100 % | | exe!fn#1883184116 | 6 % |
| exe!wWinMain | 100 % | | exe!fn#2195398410 | 5 % |
| exe!fn#1883184116 | 100 % | | exe!fn#1301483273 | 4 % |
| KERNEL32.DLL!BaseThreadInitThunk | 100 % | | KERNEL32.DLL!QueryPerformanceCounter | 1 % |
| exe!fn#2939883582 | 100 % | | exe!fn#206111496 | 1 % |
| exe!fn#137435884 | 100 % | | exe!fn#1869680592 | 1 % |
| exe!fn#3054898009 | 100 % | | exe!fn#1357649720 | 1 % |
| exe!fn#3649178469 | 100 % | | exe!fn#3573362473 | 1 % |
| ntdll.dll!RtlUserThreadStart | 100 % | | exe!fn#1509364729 | 1 % |
| exe!fn#2266239139 | 93 % | | exe!fn#742131191 | 1 % |
| exe!fn#3179286985 | 93 % | | exe!fn#1411721634 | 1 % |

- busiest threads in the frame (CPU cycles, window 156.899 ms): MAIN tid 37488 340 Mcyc, redDispatcher2 287 Mcyc, redDispatcher12 172 Mcyc, redDispatcher1 97 Mcyc, redDispatcher6 88 Mcyc, redDispatcher4 86 Mcyc, redDispatcher3 80 Mcyc, redDispatcher8 77 Mcyc
- other threads, functions in the top 12 frames of their samples: KERNEL32.DLL!BaseThreadInitThunk (581), ntdll.dll!RtlUserThreadStart (559), exe!fn#225905956 (357), exe!fn#225250418 (353), ntdll.dll!NtWaitForSingleObject (337), KERNELBASE.dll!WaitForSingleObjectEx (337), exe!fn#2246119540 (304), ntdll.dll!ZwDelayExecution (99), KERNELBASE.dll!SleepEx (99), ntdll.dll!RtlDelayExecution (99)

| main thread: engine call site (innermost exe frames, inner < outer) | share |
|---|---:|
| fn#1883184116 < fn#488773460 < fn#2463049284 | 73 % |
| fn#1307381580 < fn#2195398410 < fn#1883184116 | 6 % |
| fn#2195398410 < fn#1883184116 < fn#488773460 | 4 % |
| fn#1883184116 < fn#464065332 < fn#765864632 | 4 % |
| fn#1301483273 < fn#1248140025 < fn#1411721634 | 2 % |
| fn#1301483273 < fn#2090212533 < fn#1404314253 | 2 % |
| fn#2195398410 < fn#1883184116 < fn#464065332 | 1 % |
| fn#3573362473 < fn#2960989540 < fn#2826251985 | 1 % |

- other threads: 42 of 603 samples busy (not in a wait/sleep/yield)
- busy samples by top-of-stack module: exe 88 %, ntdll.dll 7 %, PhysX3_x64.dll 2 %, PhysX3Common_x64.dll 2 %

| redDispatcher2 (287 Mcyc; 17 busy samples, 36 to 143 ms): engine call site | share |
|---|---:|
| fn#260375395 < fn#1336149986 < fn#470287526 | 12 % |
| fn#146997900 < fn#3249541440 < fn#57543930 | 12 % |
| fn#1336149986 < fn#470287526 < fn#1174429230 | 12 % |
| fn#2904890430 < fn#1730549868 < gamePersistencySystem::OnGameSave | 6 % |
| fn#1443104784 < fn#1336149986 < fn#470287526 | 6 % |
| fn#1469909033 < fn#1336149986 < fn#470287526 | 6 % |
| top of stack: exe!fn#146997900 18 %, exe!fn#1336149986 12 %, exe!fn#260375395 12 %, exe!fn#2904890430 6 %, exe!fn#740754935 6 % | |

| redDispatcher12 (172 Mcyc; 7 busy samples, 36 to 143 ms): engine call site | share |
|---|---:|
| fn#3681758126 < fn#2091259703 < fn#3634763019 | 29 % |
| fn#3775533629 < fn#3412136321 < fn#3681758126 | 14 % |
| fn#2091259703 < fn#3634763019 < fn#3358724626 | 14 % |
| fn#2191460497 < fn#2091259703 < fn#3634763019 | 14 % |
| fn#3412136321 < fn#3681758126 < fn#2091259703 | 14 % |
| fn#1696545901 < JobDispatcher_DispatchParallelJob [sdk] < fn#1063524067 | 14 % |
| top of stack: exe!fn#3681758126 29 %, exe!fn#3775533629 14 %, exe!fn#2191460497 14 %, ntdll.dll!NtReleaseSemaphore 14 %, exe!fn#2091259703 14 % | |

| redDispatcher1 (97 Mcyc; 5 busy samples, 41 to 143 ms): engine call site | share |
|---|---:|
| fn#3462662974 < fn#2087423277 < fn#2848205931 | 20 % |
| fn#1698766416 < fn#3784909077 < fn#2643072423 | 20 % |
| fn#2062485922 < fn#710411634 < fn#1707804825 | 20 % |
| fn#4039912614 < fn#479277099 < fn#2332431639 | 20 % |
| fn#4039381252 < fn#761018722 < fn#1807625468 | 20 % |
| top of stack: PhysX3_x64.dll!??0ProjectionPlaneProperty@physx@@QEAA@XZ 20 %, ntdll.dll!ZwClearEvent 20 %, exe!fn#2062485922 20 %, exe!fn#4039381252 20 %, exe!fn#3462662974 20 % | |

## stall_1795662940251_132.txt: 132.3 ms frame, 87 main-thread samples, 438 other-thread samples

- marks: -3552.210 ms: end save_04_normal; -36.635 ms: request save_05_forced

| main thread, inclusive | share | | top of stack | share |
|---|---:|---|---|---:|
| exe!fn#137435884 | 100 % | | ntdll.dll!RtlQueryPerformanceCounter | 45 % |
| ntdll.dll!RtlUserThreadStart | 100 % | | USER32.dll!PeekMessageW | 15 % |
| KERNEL32.DLL!BaseThreadInitThunk | 100 % | | ntdll.dll!ZwYieldExecution | 13 % |
| exe!fn#1875906465 | 100 % | | exe!fn#1883184116 | 10 % |
| exe!red::GameAppRunningState::OnTick | 100 % | | exe!fn#2195398410 | 5 % |
| exe!fn#3054898009 | 100 % | | exe!fn#4056026290 | 3 % |
| exe!fn#804916828 | 100 % | | exe!fn#1301483273 | 3 % |
| exe!fn#3397782418 | 100 % | | KERNEL32.DLL!QueryPerformanceCounter | 2 % |
| exe!wWinMain | 100 % | | exe!fn#1307381580 | 1 % |
| exe!fn#1883184116 | 100 % | | exe!fn#1509364729 | 1 % |
| exe!fn#3649178469 | 100 % | | ntdll.dll!NtAllocateVirtualMemory | 1 % |
| exe!fn#2939883582 | 100 % | | | |
| RED4ext.dll!RED4ext_ResolveAddress | 100 % | | | |
| exe!fn#488773460 | 93 % | | | |
| exe!fn#2266239139 | 93 % | | | |

- busiest threads in the frame (CPU cycles, window 144.128 ms): MAIN tid 37488 312 Mcyc, redDispatcher6 209 Mcyc, redDispatcher13 158 Mcyc, redDispatcher7 125 Mcyc, redDispatcher4 82 Mcyc, redDispatcher5 78 Mcyc, redDispatcher15 75 Mcyc, redDispatcher3 75 Mcyc
- other threads, functions in the top 12 frames of their samples: KERNEL32.DLL!BaseThreadInitThunk (421), ntdll.dll!RtlUserThreadStart (403), exe!fn#225905956 (241), exe!fn#225250418 (238), KERNELBASE.dll!WaitForSingleObjectEx (220), ntdll.dll!NtWaitForSingleObject (220), exe!fn#2246119540 (198), ntdll.dll!RtlDelayExecution (95), KERNELBASE.dll!SleepEx (95), ntdll.dll!ZwDelayExecution (95)

| main thread: engine call site (innermost exe frames, inner < outer) | share |
|---|---:|
| fn#1883184116 < fn#488773460 < fn#2463049284 | 79 % |
| fn#1883184116 < fn#464065332 < fn#765864632 | 6 % |
| fn#2195398410 < fn#1883184116 < fn#488773460 | 3 % |
| fn#1301483273 < fn#2090212533 < fn#1404314253 | 2 % |
| fn#4056026290 < fn#2588612770 < fn#2068061149 | 2 % |
| fn#1509364729 < fn#1411721634 < fn#1411721634 | 1 % |
| fn#3376225563 < fn#1970938517 < fn#3555462073 | 1 % |
| fn#1301483273 < fn#1248140025 < fn#1411721634 | 1 % |

- other threads: 37 of 438 samples busy (not in a wait/sleep/yield)
- busy samples by top-of-stack module: exe 95 %, audioware.dll 3 %, ntdll.dll 3 %

| redDispatcher6 (209 Mcyc; 12 busy samples, 66 to 130 ms): engine call site | share |
|---|---:|
| fn#1336149986 < fn#470287526 < fn#1174429230 | 25 % |
| fn#57543930 < gamePersistencySystem::OnGameSave < fn#978130649 | 8 % |
| fn#235542019 < fn#2794923480 < fn#2246119540 | 8 % |
| fn#3249541440 < fn#57543930 < fn#2327648558 | 8 % |
| fn#57543930 < fn#2327648558 < fn#1624314989 | 8 % |
| fn#3249541440 < fn#57543930 < gamePersistencySystem::OnGameSave | 8 % |
| top of stack: exe!fn#1336149986 25 %, exe!fn#3249541440 17 %, exe!fn#57543930 17 %, exe!fn#260375395 8 %, exe!fn#146997900 8 % | |

| redDispatcher13 (158 Mcyc; 6 busy samples, 36 to 130 ms): engine call site | share |
|---|---:|
| fn#1301483273 < fn#1248140025 < fn#3568639361 | 17 % |
| fn#3561957664 < fn#2569213712 < fn#3634763019 | 17 % |
| fn#2091259703 < fn#3634763019 < fn#3358724626 | 17 % |
| fn#2569213712 < fn#3634763019 < fn#3358724626 | 17 % |
| fn#1384845006 < fn#2091259703 < fn#3634763019 | 17 % |
| fn#3681758126 < fn#2091259703 < fn#3634763019 | 17 % |
| top of stack: exe!fn#3561957664 17 %, exe!fn#1301483273 17 %, exe!fn#1384845006 17 %, exe!fn#2091259703 17 %, exe!fn#3681758126 17 % | |

| redDispatcher7 (125 Mcyc; 4 busy samples, 36 to 130 ms): engine call site | share |
|---|---:|
| gameDynamicEntityIDSystem::OnGameRestored (+122 classes share it) < fn#2532976587 < fn#35857444 | 25 % |
| fn#1484282183 < fn#1156336297 < fn#2623411529 | 25 % |
| fn#348982494 < fn#2818915538 < fn#3235858980 | 25 % |
| fn#2248088712 < fn#3918869606 < fn#2803634419 | 25 % |
| top of stack: exe!fn#1484282183 25 %, exe!gameDynamicEntityIDSystem::OnGameRestored (+122 classes share it) 25 %, exe!fn#2248088712 25 %, exe!fn#348982494 25 % | |

## stall_1795662981295_143.txt: 142.7 ms frame, 97 main-thread samples, 626 other-thread samples

- marks: -3554.860 ms: end save_06_normal; -37.121 ms: request save_07_forced

| main thread, inclusive | share | | top of stack | share |
|---|---:|---|---|---:|
| RED4ext.dll!RED4ext_ResolveAddress | 100 % | | ntdll.dll!RtlQueryPerformanceCounter | 46 % |
| exe!fn#804916828 | 100 % | | exe!fn#1883184116 | 14 % |
| exe!red::GameAppRunningState::OnTick | 100 % | | USER32.dll!PeekMessageW | 14 % |
| exe!fn#1875906465 | 100 % | | ntdll.dll!ZwYieldExecution | 9 % |
| exe!wWinMain | 100 % | | exe!fn#1301483273 | 7 % |
| KERNEL32.DLL!BaseThreadInitThunk | 100 % | | exe!fn#2195398410 | 2 % |
| exe!fn#3397782418 | 100 % | | exe!fn#1307381580 | 1 % |
| exe!fn#137435884 | 100 % | | ntdll.dll!NtReleaseSemaphore | 1 % |
| exe!fn#2939883582 | 100 % | | exe!fn#1509364729 | 1 % |
| ntdll.dll!RtlUserThreadStart | 100 % | | exe!fn#1282739968 | 1 % |
| exe!fn#3649178469 | 100 % | | exe!fn#2859603153 | 1 % |
| exe!fn#3054898009 | 100 % | | exe!fn#2162300169 | 1 % |
| exe!fn#1883184116 | 99 % | | | |
| exe!fn#3179286985 | 92 % | | | |
| exe!fn#2463049284 | 92 % | | | |

- busiest threads in the frame (CPU cycles, window 154.102 ms): MAIN tid 37488 338 Mcyc, redDispatcher3 226 Mcyc, redDispatcher13 174 Mcyc, redDispatcher5 136 Mcyc, redDispatcher1 92 Mcyc, redDispatcher6 90 Mcyc, redDispatcher15 88 Mcyc, redDispatcher10 85 Mcyc
- other threads, functions in the top 12 frames of their samples: KERNEL32.DLL!BaseThreadInitThunk (599), ntdll.dll!RtlUserThreadStart (575), exe!fn#225905956 (309), exe!fn#225250418 (305), KERNELBASE.dll!WaitForSingleObjectEx (287), ntdll.dll!NtWaitForSingleObject (287), exe!fn#2246119540 (257), KERNELBASE.dll!SleepEx (103), ntdll.dll!RtlDelayExecution (103), ntdll.dll!ZwDelayExecution (103)

| main thread: engine call site (innermost exe frames, inner < outer) | share |
|---|---:|
| fn#1883184116 < fn#488773460 < fn#2463049284 | 79 % |
| fn#1883184116 < fn#464065332 < fn#765864632 | 5 % |
| fn#1301483273 < fn#2090212533 < fn#1404314253 | 4 % |
| fn#1301483273 < fn#1248140025 < fn#1411721634 | 3 % |
| fn#2195398410 < fn#1883184116 < fn#488773460 | 2 % |
| fn#1509364729 < fn#1411721634 < fn#1411721634 | 1 % |
| fn#1307381580 < fn#2195398410 < fn#1883184116 | 1 % |
| fn#2859603153 < fn#1412895553 < fn#2256280786 | 1 % |

- other threads: 45 of 626 samples busy (not in a wait/sleep/yield)
- busy samples by top-of-stack module: exe 87 %, ntdll.dll 11 %, audioware.dll 2 %

| redDispatcher3 (226 Mcyc; 14 busy samples, 67 to 134 ms): engine call site | share |
|---|---:|
| fn#748422632 < fn#1336149986 < fn#470287526 | 14 % |
| fn#4056026290 < gamePersistencySystem::OnGameSave < fn#978130649 | 14 % |
| fn#1336149986 < fn#470287526 < fn#1174429230 | 7 % |
| fn#278465698 < gamePersistencySystem::OnGameSave < fn#978130649 | 7 % |
| fn#1443104784 < fn#1336149986 < fn#470287526 | 7 % |
| fn#3848998010 < fn#762059641 < fn#646460820 | 7 % |
| top of stack: exe!fn#748422632 14 %, exe!fn#4056026290 14 %, exe!fn#278465698 7 %, exe!fn#1563630624 7 %, exe!fn#2090212533 7 % | |

| redDispatcher13 (174 Mcyc; 7 busy samples, 36 to 140 ms): engine call site | share |
|---|---:|
| fn#3412136321 < fn#3561957664 < fn#2569213712 | 29 % |
| fn#3561957664 < fn#2569213712 < fn#3634763019 | 14 % |
| fn#2091259703 < fn#3634763019 < fn#3358724626 | 14 % |
| fn#3681758126 < fn#2091259703 < fn#3634763019 | 14 % |
| fn#3599963825 < fn#285022148 < fn#1741891134 | 14 % |
| fn#2191460497 < fn#2091259703 < fn#3634763019 | 14 % |
| top of stack: exe!fn#3412136321 29 %, exe!fn#3599963825 14 %, exe!fn#2191460497 14 %, exe!fn#3561957664 14 %, exe!fn#2091259703 14 % | |

| redDispatcher5 (136 Mcyc; 3 busy samples, 36 to 47 ms): engine call site | share |
|---|---:|
| fn#1869680592 < fn#3573362473 < fn#2960989540 | 33 % |
| fn#2532976587 < fn#2960989540 < fn#2826251985 | 33 % |
| fn#1484282183 < fn#1156336297 < fn#2623411529 | 33 % |
| top of stack: exe!fn#1869680592 33 %, exe!fn#1484282183 33 %, exe!fn#2532976587 33 % | |

## stall_1795663022345_150.txt: 149.8 ms frame, 100 main-thread samples, 615 other-thread samples

- marks: -3568.195 ms: end save_08_normal; -37.107 ms: request save_09_forced

| main thread, inclusive | share | | top of stack | share |
|---|---:|---|---|---:|
| KERNEL32.DLL!BaseThreadInitThunk | 100 % | | ntdll.dll!RtlQueryPerformanceCounter | 48 % |
| exe!fn#3397782418 | 100 % | | ntdll.dll!ZwYieldExecution | 15 % |
| exe!fn#804916828 | 100 % | | USER32.dll!PeekMessageW | 14 % |
| exe!fn#1875906465 | 100 % | | exe!fn#1883184116 | 8 % |
| ntdll.dll!RtlUserThreadStart | 100 % | | exe!fn#1301483273 | 5 % |
| exe!fn#3054898009 | 100 % | | exe!fn#2195398410 | 3 % |
| exe!fn#137435884 | 100 % | | exe!fn#1307381580 | 2 % |
| exe!fn#2939883582 | 100 % | | exe!fn#235542019 | 1 % |
| exe!fn#3649178469 | 100 % | | exe!fn#3325959345 | 1 % |
| exe!wWinMain | 100 % | | exe!fn#461922093 | 1 % |
| exe!red::GameAppRunningState::OnTick | 100 % | | exe!fn#2125084217 | 1 % |
| RED4ext.dll!RED4ext_ResolveAddress | 100 % | | exe!fn#4200476371 | 1 % |
| exe!fn#1883184116 | 100 % | | | |
| exe!fn#3179286985 | 91 % | | | |
| exe!fn#488773460 | 91 % | | | |

- busiest threads in the frame (CPU cycles, window 157.755 ms): MAIN tid 37488 339 Mcyc, redDispatcher1 233 Mcyc, redDispatcher13 163 Mcyc, redDispatcher7 128 Mcyc, redDispatcher2 83 Mcyc, redDispatcher6 83 Mcyc, redDispatcher5 82 Mcyc, redDispatcher11 79 Mcyc
- other threads, functions in the top 12 frames of their samples: KERNEL32.DLL!BaseThreadInitThunk (593), ntdll.dll!RtlUserThreadStart (569), exe!fn#225905956 (372), exe!fn#225250418 (367), KERNELBASE.dll!WaitForSingleObjectEx (359), ntdll.dll!NtWaitForSingleObject (359), exe!fn#2246119540 (322), KERNELBASE.dll!SleepEx (97), ntdll.dll!ZwDelayExecution (97), ntdll.dll!RtlDelayExecution (97)

| main thread: engine call site (innermost exe frames, inner < outer) | share |
|---|---:|
| fn#1883184116 < fn#488773460 < fn#2463049284 | 79 % |
| fn#1883184116 < fn#464065332 < fn#765864632 | 6 % |
| fn#1301483273 < fn#2090212533 < fn#1404314253 | 4 % |
| fn#2195398410 < fn#1883184116 < fn#488773460 | 3 % |
| fn#1307381580 < fn#2195398410 < fn#1883184116 | 2 % |
| fn#2125084217 < fn#2198684041 < fn#979311633 | 1 % |
| fn#4200476371 < fn#1137517372 < fn#2090212533 | 1 % |
| fn#1301483273 < fn#1248140025 < fn#1411721634 | 1 % |

- other threads: 35 of 615 samples busy (not in a wait/sleep/yield)
- busy samples by top-of-stack module: exe 97 %, ntdll.dll 3 %

| redDispatcher1 (233 Mcyc; 14 busy samples, 58 to 133 ms): engine call site | share |
|---|---:|
| fn#1336149986 < fn#470287526 < fn#1174429230 | 36 % |
| fn#748422632 < fn#1336149986 < fn#470287526 | 14 % |
| fn#3249541440 < fn#57543930 < fn#1734545151 | 7 % |
| fn#168502633 < gamePersistencySystem::OnGameSave < fn#978130649 | 7 % |
| fn#2201946430 < fn#57543930 < fn#1655641082 | 7 % |
| fn#260375395 < fn#1336149986 < fn#470287526 | 7 % |
| top of stack: exe!fn#1336149986 36 %, exe!fn#748422632 14 %, exe!fn#3249541440 7 %, exe!fn#2201946430 7 %, exe!fn#859391156 7 % | |

| redDispatcher13 (163 Mcyc; 6 busy samples, 36 to 64 ms): engine call site | share |
|---|---:|
| fn#2091259703 < fn#3634763019 < fn#3358724626 | 33 % |
| fn#1384845006 < fn#2091259703 < fn#3634763019 | 17 % |
| fn#3561957664 < fn#2569213712 < fn#3634763019 | 17 % |
| fn#3681758126 < fn#2091259703 < fn#3634763019 | 17 % |
| fn#3412136321 < fn#3681758126 < fn#2091259703 | 17 % |
| top of stack: exe!fn#2091259703 33 %, exe!fn#3681758126 17 %, exe!fn#1384845006 17 %, exe!fn#3561957664 17 %, exe!fn#3412136321 17 % | |

| redDispatcher7 (128 Mcyc; 4 busy samples, 36 to 144 ms): engine call site | share |
|---|---:|
| fn#415045409 < fn#3288805117 < fn#35857444 | 25 % |
| fn#2246119540 < fn#225905956 < fn#225250418 | 25 % |
| fn#3573362473 < fn#2960989540 < fn#2826251985 | 25 % |
| fn#222047576 < fn#3288805117 < fn#35857444 | 25 % |
| top of stack: exe!fn#2246119540 25 %, exe!fn#415045409 25 %, exe!fn#222047576 25 %, exe!fn#3573362473 25 % | |

## All stalls together (main thread)

| inclusive (share of samples whose stack contains it) | share |
|---|---:|
| exe!red::GameAppRunningState::OnTick | 99.8 % |
| exe!fn#2939883582 | 99.8 % |
| RED4ext.dll!RED4ext_ResolveAddress | 99.8 % |
| exe!fn#1875906465 | 99.8 % |
| exe!wWinMain | 99.8 % |
| exe!fn#3054898009 | 99.8 % |
| ntdll.dll!RtlUserThreadStart | 99.8 % |
| KERNEL32.DLL!BaseThreadInitThunk | 99.8 % |
| exe!fn#3397782418 | 99.8 % |
| exe!fn#804916828 | 99.8 % |
| exe!fn#3649178469 | 99.8 % |
| exe!fn#137435884 | 99.6 % |
| exe!fn#1883184116 | 99.4 % |
| exe!fn#488773460 | 91.8 % |
| exe!fn#1952002048 | 91.8 % |
| exe!fn#2463049284 | 91.8 % |
| exe!fn#310786660 | 91.8 % |
| exe!fn#2266239139 | 91.8 % |
| exe!fn#3179286985 | 91.8 % |
| ntdll.dll!RtlQueryPerformanceCounter | 46.3 % |
| USER32.dll!PeekMessageW | 25.9 % |
| ntdll.dll!ZwYieldExecution | 11.8 % |
| exe!fn#3645326429 | 11 % |
| exe!fn#2332431639 | 10 % |
| exe!fn#3410967469 | 8 % |
| exe!fn#862787170 | 8 % |
| exe!fn#765864632 | 7.6 % |
| exe!fn#4171895328 | 7.6 % |
| exe!fn#492311298 | 7.6 % |
| exe!fn#464065332 | 7.6 % |

| top of stack (where the time is spent) | share |
|---|---:|
| ntdll.dll!RtlQueryPerformanceCounter | 46.3 % |
| USER32.dll!PeekMessageW | 14.1 % |
| ntdll.dll!ZwYieldExecution | 11.8 % |
| exe!fn#1883184116 | 9 % |
| exe!fn#1301483273 | 4.9 % |
| exe!fn#2195398410 | 3.7 % |
| exe!fn#1307381580 | 2.7 % |
| KERNEL32.DLL!QueryPerformanceCounter | 1 % |
| exe!fn#1509364729 | 0.8 % |
| exe!fn#4056026290 | 0.6 % |
| exe!fn#1282739968 | 0.4 % |
| exe!fn#2859603153 | 0.2 % |
| exe!red::memory::DefaultAllocator::Free | 0.2 % |
| exe!fn#235542019 | 0.2 % |
| exe!fn#3325959345 | 0.2 % |
| exe!fn#2125084217 | 0.2 % |
| ntdll.dll!NtWaitForAlertByThreadId | 0.2 % |
| exe!fn#3462662974 | 0.2 % |
| exe!fn#461922093 | 0.2 % |
| ntdll.dll!NtAllocateVirtualMemory | 0.2 % |
| exe!fn#1357649720 | 0.2 % |
| exe!fn#742131191 | 0.2 % |
| exe!fn#1259023687 | 0.2 % |
| exe!fn#3573362473 | 0.2 % |
| exe!fn#2552504311 | 0.2 % |
| exe!fn#206111496 | 0.2 % |
| exe!fn#1592407501 | 0.2 % |
| exe!fn#1869680592 | 0.2 % |
| exe!fn#2162300169 | 0.2 % |
| exe!fn#1411721634 | 0.2 % |

- top-of-stack module share: ntdll.dll 59 %, exe 26 %, USER32.dll 14 %, KERNEL32.DLL 1 %
- CPU cycles by thread kind, all stalls: redDispatcher# 6942 Mcyc, MAIN 1639 Mcyc, unnamed 80 Mcyc, cpal_wasapi_out 22 Mcyc, audioware 6 Mcyc, RawTcpNetworkThread 6 Mcyc, GamepadObserver 6 Mcyc, redIOWorker# 2 Mcyc, WatchdogThread 1 Mcyc

## Game-system save hooks on busy stacks (all dumps)

Busy samples: main 490, workers 192 (worker samples in a wait/sleep/yield excluded). A sample counts for a hook when the hook is anywhere on its stack.

| hook (vtable slot per SDK, class from the live vtable map) | thread | samples | share of busy samples |
|---|---|---:|---:|
| gamePersistencySystem::OnGameSave | workers | 33 | 17.2 % |
| gameCommunitySystem::OnBeforeGameSave | workers | 29 | 15.1 % |
| gameStatsSystem::OnBeforeGameSave | workers | 12 | 6.2 % |
| gameCommunitySystem::OnGameSave | workers | 10 | 5.2 % |
| gameContainerManager::OnGameSave | workers | 4 | 2.1 % |
| gameInventoryManager::OnGameSave | workers | 3 | 1.6 % |
| gameScriptableSystemsContainer::OnBeforeGameSave | main | 3 | 0.6 % |
| gameScriptableSystemsContainer::OnGameSave | workers | 2 | 1 % |
| gameTransformAnimatorSaveSystem::OnGameSave | workers | 2 | 1 % |
| questQuestsSystem::OnGameSave | workers | 2 | 1 % |
| gameDeviceSystem::OnGameSave | workers | 2 | 1 % |
| gameGodModeSystem::OnBeforeGameSave | workers | 1 | 0.5 % |
| scnSceneSystem::OnGameSave | workers | 1 | 0.5 % |
| questQuestsSystem::OnBeforeGameSave | main | 1 | 0.2 % |
| gameStatsSystem::OnGameSave | workers | 1 | 0.5 % |
| gameCommunitySystem::OnAfterGameSave | workers | 1 | 0.5 % |
| gameJournalManager::OnGameSave | workers | 1 | 0.5 % |
