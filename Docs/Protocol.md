# 两条硬件链路与独立音频输入

## 参考与取舍

| 依据 | 设计取舍 |
| --- | --- |
| [MicFlow 实机记录](https://github.com/Lucas-learner/MicFlow/blob/75ca29a2a9c84d8db4403dfbefaeff70bc04291f/DEVELOPMENT.md) 与[状态样本](https://github.com/Lucas-learner/MicFlow/blob/75ca29a2a9c84d8db4403dfbefaeff70bc04291f/tests/DecoderTest.swift) | 两版一代固件有约 110 ms 配对键脉冲。启用原生蓝牙通话音频时，串口流可能停发。只开标准 SPP，同一条流分出音频和按键。 |
| [jtc268 在 Android 上的状态记录](https://github.com/jtc268/dji-mic-mini-action-button) | 交叉检查配对键偏移与样本。三组公开状态字节放在测试目录，不含原始人声。 |
| [MicTrigger 的接收器监控](https://github.com/josh-vincent/dji-mic-mini/blob/e00f7183c513b889d3da06692dec8696a505ed9c/Sources/MicTrigger/Services/DJIButtonMonitor.swift) | 确认接收器消费控制事件和独占打开方式。独占失败时显示占用，避免按键同时改变系统音量。 |
| [mickey 的原生 HID 处理](https://github.com/shaanguan/mickey/blob/469618382ce8a32ddda813d30fa0f04c9db26032/mickey.m) | 限定接收器与 HID 集合，按事件时间识别连击。只输出用户配置的快捷键，不读写剪贴板。 |
| [Apple 音频服务器插件](https://developer.apple.com/documentation/coreaudio/creating-an-audio-server-driver-plug-in)、[自定义属性](https://developer.apple.com/documentation/coreaudio/audioserverplugincustompropertyinfo)及[设备运行状态](https://developer.apple.com/documentation/coreaudio/audiohardwaredevice/isrunninginaprocess) | 使用输入专用 HAL 插件和 Core Audio 属性传送 PCM。运行状态由系统报告。 |
| [Google liblc3 v1.1.3](https://github.com/google/liblc3/tree/96a3af0beb5487aca3b98a4b992a539a1f6d80d1) | 直接从上游引入编解码库，应用静态链接。来源和许可见 [UPSTREAM.txt](../Vendor/liblc3/UPSTREAM.txt) 与 [LICENSE](../Vendor/liblc3/LICENSE)。 |

这些资料描述的是其他设备或系统接口。解析器、手势状态机、连接管理、插件和界面在此项目中独立实现。具体套装的兼容性以[真机验收](Hardware.md)为准。

## 蓝牙直连

1. [Bluetooth.swift](../Sources/MenuApp/Bluetooth.swift) 在蓝牙授权后查找已配对且已连接的一代设备，通过 IOBluetooth 打开标准 SPP（UUID 0x1101，RFCOMM 12）。若服务记录指向其他通道则拒绝。**不探测私有通道 10、11**，参考项目报告过固件卡死。
2. [Radio.swift](../Sources/RemoteCore/Radio.swift) 增量接收字节。外层以 `AA` 开始，跟着两字节大端长度，合法高 6 位为 0 到 8 个 125 字节帧，低 10 位为额外控制区长度，最后是 `A5`。只在完整包到齐后处理。尾部残片跨回调保留。
3. 每帧从 0 开始计数。偏移 12 为循环序号，13 到 123 为 111 字节 LC3plus。偏移 6 和 10 应为 `55`、`10`，取偏移 11 组装状态。22 字节状态以 `55` 起始，长度低 7 位为 22，偏移 7、8 为 `01 77`。偏移 9 存储对 10 到 21 字节计算的 CRC-8（初值 0x77，反射多项式 0x8C）。偏移 12 仅接受 0 或 1。跳号、校验错误、丢失帧头均可中断当前手势。
4. [StreamWorker.swift](../Sources/MenuApp/StreamWorker.swift) 始终处理已连接通道内的按键报告。待机时不创建解码器。客户端开始读取时，如果当前包已有一部分在缓冲区，只继续读取它的按键数据，下一整包才进入解码。一个 5 ms 的 LC3plus 帧解成 240 个浮点采样，允许对最多 4 个连续丢失帧做丢包隐藏。
5. [Bluetooth.swift](../Sources/MenuApp/Bluetooth.swift) 在收到校验通过且足够新的状态后才将串口标记为可用。接收端只读取数据，不向发射器发送控制指令。若其他应用在用 DJI 的原生蓝牙通话音频，放开串口，等待系统释放它。

## USB 接收器

[USB.swift](../Sources/MenuApp/USB.swift) 只申请独占 `2CA3` 的 `4011`、`4015` 或 `4115`（DJI Mic Mini 2S 为 `4015` / `4115`，experimental, untested on hardware）、USB 传输、消费控制页 `0x0C`、主用量 `0x01` 的 HID 集合。把用量 `0xE9` 与 `0xEA` 的并集当作一个键，只有集合从空变为非空或反向变化时才产生边沿。一次只接受同一接收器的事件。两个发射器若都配到同一接收器，不能从 HID 事件区分操作者。

[ReceiverAudio.swift](../Sources/MenuApp/ReceiverAudio.swift) 只在以下条件同时满足时启动采集。

- 独立输入正在被读取，监听开启，当前路由允许 USB。
- 检测到目标 VID/PID，Core Audio 只列出一个符合名称和传输类型要求的输入，且用户明确允许了麦克风访问。
- [AVCaptureDevice](https://developer.apple.com/documentation/avfoundation/avcapturedevice/init%28uniqueid%3A%29) 可以用该 UID 解析到已连接的音频设备，设备仍匹配 USB 传输类型及接收器名称。

这条路径没有默认设备兜底。[会话输出](https://developer.apple.com/documentation/avfoundation/avcaptureaudiodataoutput/audiosettings)只在本地转换成 48 kHz、单声道、小端 Float32。校验格式和字节数后，按最多 3840 个采样拆包。请求结束时撤销委托并停止会话。使用接收器原生输入的客户端可独立于这条转接路径工作。

## 独立听写输入

[AudioRoutes.swift](../Sources/MenuApp/AudioRoutes.swift) 观察设备清单、服务重启和[设备运行状态](https://developer.apple.com/documentation/coreaudio/audiohardwaredevice/isrunninginaprocess)。程序没有读写系统默认输入、输出、提示音设备的逻辑。默认设备检查只存在于独立测试工具中。

- **按需传输。** 虚拟设备的 UID 为 `local.dji-vibe-mic.input.v2`。只有设备已加载、写入属性可用且客户端正在读取时，才打开解码或 USB 转接。试按和电平表都不能独立启动声音处理。最后一位读取者退出后，释放源、解码器和暂存 PCM。
- **回退顺序。** 蓝牙优先时，使用可用且未被通话音频占用的蓝牙链路，其次是获准的指定 USB 接收器，最后是静音。仅蓝牙和仅 USB 模式不跨链路。恢复时仍然使用同一个虚拟输入。不会更改系统设置、改变硬件配对或切到内置麦克风。
- **交接边界。** [AudioWriter.swift](../Sources/MenuApp/AudioWriter.swift) 为每次交接更换代次。旧回调即使晚到也不能向新会话写入。串行队列按旧写入、清空、新写入排序，最多接收 4 批待写数据，丢弃超过 120 ms 的积压。按键处理不等待跨进程写入。
- **传输格式。** [MicAudio.c](../Sources/MicAudio/MicAudio.c) 唯一的属性写操作针对虚拟设备的自定义属性 `pcm2`。CFData 的前 8 字节是主机字节序的 `mach_absolute_time`，之后为浮点 PCM。只有时间戳表示清空。读取属性始终返回空数据。
- **写入隔离。** 驱动按 HAL 提供的进程 ID 限制并发写入。当前写入者有 500 毫秒的续期时间，期间拒绝其他进程写入或清空。换写入者先清队列。该机制不鉴别首位写入者的签名，拥有本机 HAL 写入能力的其他进程仍可能先取得写入权。客户端读取虚拟输入的授权由系统管理。
- **只提供输入。** [DictationInput.c](../Driver/DictationInput.c) 仅有一条 48 kHz 单声道输入流，没有输出流。系统默认设备及系统提示音设备的[候选标记](https://developer.apple.com/documentation/coreaudio/kaudiodevicepropertydevicecanbedefaultdevice)均为 0。驱动只接受当前读取会话开始、最近一次清空之后且不在未来的时间戳。无读取者时写入会被忽略。
- **实时回调。** [有界缓冲区](../Driver/Buffer.h) 在生产端串行写入，实时读取端不加互斥锁、不分配内存。以 40 ms 为初始缓冲目标，用小幅采样速率补偿时钟漂移。同一采样时刻的重复读取返回同一块数据。断流后填静音，清空后不再返回上一段音频。

## 重连和功耗

系统的[蓝牙连接通知](https://developer.apple.com/documentation/iobluetooth/iobluetoothdevice/register%28forconnectnotifications%3Aselector%3A%29)、串口关闭事件、HID 移除事件和 Core Audio 属性通知驱动大部分状态变化。连接恢复指的是 macOS 已重新连接到发射器，或接收器可用。程序不会强行抢回已经配给其他设备的发射器。

[WakePlan.swift](../Sources/MenuApp/WakePlan.swift) 只安排最近一次必要检查。通知正常、没有音频客户端时，每 30 秒复核一次设备状态。读取期间复核间隔缩短到 2 秒。通知注册失败时每秒补查。已连接的蓝牙按最后一份有效报告安排轻量心跳检查，不随每个音频帧重扫系统设备。串口失败按 0.6、1.2、2.5、5、10 秒退避。切换、暂停、睡眠及会话失活会清空在途按键和音频。暂停与睡眠不安排设备定时检查。

蓝牙发射器通过同一条串口持续传送压缩数据和按键报告。按需处理节省的是本机解码、写入和 USB 采集开销，不能保证发射器本身停止采音或无线传输。

## 按键时序

[手势状态机](../Sources/RemoteCore/Gestures.swift)只在松开后计数。按住超过约 700 ms、前沿相隔不足 80 ms、第四击到达或明显过期时，放弃这一组。按键到达与判定时间相同时优先处理按键。每次等待结束后只提交一个动作。

| 标准档 | 第一次按下后确认单击 | 第二次按下后确认双击 | 第三次按下后确认三击 |
| --- | --- | --- | --- |
| 蓝牙 | 440 ms | 550 ms | 440 ms |
| USB | 400 ms + 18 ms | 510 ms + 18 ms | 400 ms + 18 ms |

这是正常短按的**算法窗口**，不含物理上报、系统调度、听写服务耗时。较晚松开会顺延截止时间。蓝牙以 5 ms 的帧序列推进，每 22 帧得到一次状态，窗口向上对齐 110 ms。只有新鲜、校验通过的空闲报告能确认动作。连续两个按下状态有歧义，整组取消。USB 使用 HID 时间戳与一次性定时器，额外留 18 ms 消化临界点前排队的事件。

[Interaction.swift](../Sources/MenuApp/Interaction.swift) 隔离蓝牙、USB 和屏幕试按。切换链路后先等一段安静时间。[Keyboard.swift](../Sources/MenuApp/Keyboard.swift) 在第一击与发送前核对前台进程、窗口和焦点对象。使用系统事件计数及距离上一次事件的时间，覆盖按键信号已经抵达、主线程还没开始处理的间隙。焦点查询或发送准备达到 100 ms 就放弃。不会查询输入内容、键码或鼠标坐标。只有完整构造出按键和逆序松开事件后才投递。

## 验证范围

- Swift 测试从三组真实状态字节合成外层包，覆盖任意拆包、粘包、序号回卷、重复帧、校验错误、连击边界与中断。对三击的 154 个位置分别移除 1 帧和 22 帧，检查不产生发送动作。
- 合成 1 kHz 信号经实际 LC3plus 编解码与按键流复用。在实际后台队列按 25 ms 一批送入，包含输出阻塞的独立用例。快捷键测试在内存里核对 Core Graphics 事件，不向其他应用发键。
- [路由测试](../Tests/MenuAppTests/RouteTests.swift)覆盖 192 种需求、权限、模式与可用性组合。[USB 格式测试](../Tests/MenuAppTests/ReceiverTests.swift)使用合成的 Core Media 样本，覆盖 8 种缓冲区长度与不兼容的格式。切换测试覆盖无读者时不创建解码器、旧回调失效，以及蓝牙不完整包的 633 个切分位置。
- [HAL 宿主](../Tests/HAL/Host.c) 用 CFPlugIn 加载归档中的驱动，检查设备描述、输入方向、大小校验、清空及多客户端生命周期。对 128 至 4096 帧的六种缓冲区分别以 ±200 ppm 时钟偏差、约 ±4 ms 抖动模拟 120 秒，合计 24 分钟。
- 本地回归测试使用独立测试宿主和临时应用副本，不往系统音频目录写入。系统实际加载、跨进程写入与真实客户端占用见[本机验证](Verification.md)。硬件按键与听写仍需按[真机清单](Hardware.md)验收。
