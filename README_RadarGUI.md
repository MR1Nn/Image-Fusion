# 毫米波雷达上位机 (Millimeter Wave Radar GUI)

## 概述

这是一个基于MATLAB App Designer开发的毫米波雷达上位机软件，提供完整的雷达数据采集、处理、显示和分析功能。

## 主要特性

### 🎯 核心功能
- **实时数据采集**: 支持串口通信，实时接收下位机数据
- **相位处理**: 原始相位显示、相位解缠、FIR滤波处理
- **灵活显示**: 支持子图模式、独立窗口、自定义布局
- **数据导出**: CSV、MAT格式数据保存
- **配置管理**: 完整的参数配置和保存系统

### 📊 数据处理能力
- 高级相位解缠算法（标准、质量引导、最小范数）
- 自适应FIR滤波器设计
- 实时信号统计分析
- 峰值检测和时间间隔计算
- FFT频谱分析

### 🖥️ 用户界面
- 直观的菜单栏和工具栏
- 可配置的图像显示布局（1x1 到 6x6）
- 实时状态监控
- 进度指示和错误提示

## 文件结构

```
├── MillimeterWaveRadarGUI.mlapp    # 主应用程序文件
├── PhaseProcessingUtils.m          # 相位处理工具类
├── RadarDataManager.m              # 数据通信管理类
├── PlotManager.m                   # 图像显示管理类
├── ConfigManager.m                 # 配置管理类
├── RadarGUI_Demo.m                 # 演示脚本
└── README_RadarGUI.md              # 说明文档
```

## 快速开始

### 1. 环境要求
- MATLAB R2020b 或更高版本
- App Designer 工具箱
- Signal Processing Toolbox（用于滤波功能）
- Instrument Control Toolbox（用于串口通信）

### 2. 启动应用程序

#### 方法一：直接运行主程序
```matlab
% 在MATLAB命令窗口中执行
app = MillimeterWaveRadarGUI;
```

#### 方法二：运行演示脚本
```matlab
% 运行完整的功能演示
run('RadarGUI_Demo.m');
```

### 3. 基本使用流程

1. **设备连接**
   - 在控制面板中选择COM端口和波特率
   - 点击"连接"按钮建立与下位机的连接

2. **配置参数**
   - 设置图像布局（行数、列数）
   - 配置FIR滤波器参数
   - 选择数据处理选项

3. **开始采集**
   - 点击工具栏的"开始采集"按钮
   - 实时查看原始相位、解缠相位、滤波相位

4. **数据分析**
   - 使用"工具"菜单中的信号处理功能
   - 查看统计信息和频谱分析结果

5. **数据保存**
   - 通过"文件"菜单保存数据
   - 支持MAT和CSV格式导出

## 详细功能说明

### 数据处理功能

#### 相位解缠
```matlab
% 使用不同的解缠方法
unwrappedPhase = PhaseProcessingUtils.advancedPhaseUnwrapping(wrappedPhase, 'standard');
unwrappedPhase = PhaseProcessingUtils.advancedPhaseUnwrapping(wrappedPhase, 'quality_guided');
unwrappedPhase = PhaseProcessingUtils.advancedPhaseUnwrapping(wrappedPhase, 'minimum_norm');
```

#### FIR滤波
```matlab
% 配置滤波器参数
filterParams = struct();
filterParams.type = 'lowpass';
filterParams.order = 50;
filterParams.cutoff = 100;  % Hz
filterParams.window = 'hamming';
filterParams.adaptive = true;

% 应用滤波器
filteredData = PhaseProcessingUtils.adaptiveFIRFilter(phaseData, samplingRate, filterParams);
```

#### 峰值检测
```matlab
% 查找相位峰值
peakParams = struct();
peakParams.minPeakHeight = threshold;
peakParams.minPeakDistance = minDistance;

[peaks, peakTimes, avgInterval] = PhaseProcessingUtils.findPhasePeaks(phaseData, timeVector, peakParams);
```

### 图像显示管理

#### 设置布局
```matlab
% 创建图像管理器
plotMgr = PlotManager(parentContainer);

% 设置2x2子图布局
plotMgr.setLayout(2, 2, 'subplot');

% 设置独立窗口模式
plotMgr.setLayout(2, 2, 'independent');
```

#### 绘制数据
```matlab
% 单组数据绘制
config = struct('title', '相位数据', 'xlabel', '时间(s)', 'ylabel', '相位(rad)');
plotMgr.plotData(1, timeVector, phaseData, config);

% 多组数据绘制
dataCell = {{t1, y1, 'label1'}, {t2, y2, 'label2'}};
plotMgr.plotMultipleData(1, dataCell, config);
```

### 配置管理

#### 基本配置操作
```matlab
% 创建配置管理器
configMgr = ConfigManager('config.mat');

% 设置参数
configMgr.set('Connection', 'COMPort', 'COM3');
configMgr.set('Filter', 'CutoffFreq', 100);

% 获取参数
comPort = configMgr.get('Connection', 'COMPort');

% 保存配置
configMgr.saveConfig();
```

### 数据通信

#### 串口通信设置
```matlab
% 创建数据管理器
dataManager = RadarDataManager('COM1', 115200);

% 连接设备
if dataManager.connect()
    fprintf('设备连接成功\n');
end

% 设置数据回调
dataManager.setDataCallback(@(frame) processFrame(frame));

% 开始数据采集
dataManager.startContinuousAcquisition();
```

## 自定义扩展

### 添加新的信号处理算法

1. 在`PhaseProcessingUtils.m`中添加静态方法：
```matlab
function result = customProcessing(inputData, parameters)
    % 自定义处理算法
    % 实现具体的信号处理逻辑
    result = processedData;
end
```

2. 在主GUI中调用：
```matlab
processedData = PhaseProcessingUtils.customProcessing(rawData, params);
```

### 自定义数据格式

修改`RadarDataManager.m`中的数据格式配置：
```matlab
obj.DataFormat = struct(...
    'frameHeader', [0xAA, 0x55, 0x01, 0x02], ...
    'frameSize', 256, ...
    'phaseDataOffset', 8, ...
    'phaseDataLength', 240, ...
    'checksumOffset', 252, ...
    'frameFooter', [0x0D, 0x0A] ...
);
```

### 添加新的显示模式

在`PlotManager.m`中扩展显示模式：
```matlab
function createCustomLayout(obj)
    % 实现自定义布局逻辑
end
```

## 性能优化建议

### 实时处理优化
- 使用循环缓冲区减少内存分配
- 启用实时模式优化图像更新
- 合理设置数据缓冲区大小

### 大数据处理
- 分块处理大数据集
- 使用并行计算工具箱（如可用）
- 优化滤波器阶数和算法选择

## 故障排除

### 常见问题

1. **串口连接失败**
   - 检查COM端口是否正确
   - 确认设备驱动程序已安装
   - 检查端口是否被其他程序占用

2. **数据显示异常**
   - 检查数据格式配置
   - 验证相位数据范围
   - 确认时间向量长度匹配

3. **滤波效果不佳**
   - 调整滤波器阶数
   - 检查截止频率设置
   - 尝试不同的窗函数

4. **内存使用过高**
   - 减少数据缓冲区大小
   - 定期清理历史数据
   - 优化图像更新频率

### 调试模式

启用调试模式获取更多信息：
```matlab
configMgr.set('Advanced', 'DebugMode', true);
configMgr.set('Advanced', 'LogLevel', 'debug');
```

## 开发计划

### 已完成功能
- ✅ 基础GUI框架
- ✅ 串口通信
- ✅ 相位处理算法
- ✅ 图像显示管理
- ✅ 配置系统
- ✅ 数据导出

### 计划中功能
- 🔄 网络通信支持
- 🔄 实时数据录制回放
- 🔄 高级信号分析工具
- 🔄 自动化测试框架
- 🔄 插件系统

## 技术支持

### 联系方式
- 技术问题：请提交Issue
- 功能建议：欢迎Pull Request
- 文档改进：欢迎贡献

### 参考资料
- [MATLAB App Designer文档](https://www.mathworks.com/help/matlab/app-designer.html)
- [Signal Processing Toolbox](https://www.mathworks.com/help/signal/)
- [Instrument Control Toolbox](https://www.mathworks.com/help/instrument/)

## 许可证

本项目采用MIT许可证，详见LICENSE文件。

## 更新日志

### v1.0.0 (2024-10-03)
- 初始版本发布
- 实现核心功能模块
- 完成基础文档

---

**注意**: 本软件仅供学习和研究使用，实际应用时请根据具体硬件要求进行适配和测试。