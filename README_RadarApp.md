# 毫米波雷达上位机

这是一个基于MATLAB App Designer开发的毫米波雷达上位机应用程序，用于实时显示和处理毫米波雷达数据。

## 功能特性

### 主要功能
- **实时数据显示**: 支持串口、文件和模拟数据源
- **相位处理**: 原始相位、解缠相位、FIR滤波相位显示
- **信号处理**: FIR滤波、峰值检测、相位解缠
- **数据保存**: 支持CSV格式导出和图像保存
- **自定义布局**: 用户可配置显示行列数和显示模式

### 界面布局
- **菜单栏**: 文件、视图、工具、帮助菜单
- **工具栏**: 快速访问常用功能
- **主显示区域**: 多标签页显示不同类型的相位图
- **控制面板**: 数据源配置、布局设置、信号处理、数据保存

## 使用方法

### 启动应用
```matlab
% 方法1: 运行启动脚本
runRadarApp

% 方法2: 直接启动App
app = MillimeterWaveRadarApp
```

### 数据源配置
1. **串口连接**: 
   - 选择"串口"数据源
   - 点击"连接"按钮
   - 默认配置: COM3, 115200波特率 (Windows)
   - Linux用户需要修改为: /dev/ttyUSB0

2. **文件数据**:
   - 选择"文件"数据源
   - 支持.mat, .csv, .txt格式
   - 点击"连接"按钮选择文件

3. **模拟数据**:
   - 选择"模拟数据"数据源
   - 点击"连接"生成模拟的呼吸和心跳信号

### 布局配置
- **行列设置**: 在控制面板中设置显示的行数和列数
- **显示模式**: 选择子图模式或独立窗口模式
- **应用布局**: 点击"应用布局"按钮更新显示

### 信号处理
1. **相位解缠**: 点击"相位解缠"按钮处理原始相位数据
2. **FIR滤波**: 点击"FIR滤波"按钮，配置滤波器参数
3. **峰值检测**: 点击"峰值检测"按钮，检测信号峰值

### 数据保存
- **CSV导出**: 导出所有处理后的数据为CSV格式
- **图像保存**: 保存当前显示的图像
- **自动保存**: 启用自动保存功能

## 文件结构

```
/workspace/
├── MillimeterWaveRadarApp.mlapp          # 主应用文件
├── MillimeterWaveRadarApp_callbacks.m    # 回调函数
├── runRadarApp.m                         # 启动脚本
└── README_RadarApp.md                    # 说明文档
```

## 系统要求

- MATLAB R2018b或更高版本
- Signal Processing Toolbox (用于FIR滤波器)
- 串口通信需要Serial Communication Toolbox

## 配置说明

### 串口配置
根据您的系统修改串口配置:

**Windows**:
```matlab
serialPortObj = serialport('COM3', 115200);
```

**Linux**:
```matlab
serialPortObj = serialport('/dev/ttyUSB0', 115200);
```

**macOS**:
```matlab
serialPortObj = serialport('/dev/tty.usbserial-XXXX', 115200);
```

### 数据格式
应用期望接收的数据格式:
- 一维数组，包含相位数据
- 采样率: 1kHz (可在代码中修改)
- 数据类型: double

## 扩展功能

### 添加新的信号处理算法
在`MillimeterWaveRadarApp_callbacks.m`中添加新的处理函数:

```matlab
function newProcessingFunction(app, event)
    % 新的信号处理算法
    if ~isempty(rawPhaseData)
        % 处理逻辑
        processedData = yourAlgorithm(rawPhaseData);
        % 更新显示
        updatePlots(app);
    end
end
```

### 添加新的显示标签页
在`MillimeterWaveRadarApp.mlapp`中添加新的标签页:

```matlab
% 创建新标签页
app.NewTab = uitab(app.MainTabGroup);
app.NewTab.Title = '新功能';

% 创建对应的坐标轴
app.NewAxes = uiaxes(app.NewTab);
app.NewAxes.Position = [10 10 700 650];
```

## 故障排除

### 常见问题
1. **串口连接失败**: 检查串口号和波特率设置
2. **数据加载失败**: 确保文件格式正确
3. **滤波器设计失败**: 检查Signal Processing Toolbox是否安装

### 调试模式
在MATLAB命令窗口中运行:
```matlab
% 启用调试模式
dbstop if error
runRadarApp
```

## 版本历史

- **v1.0**: 初始版本，包含基本功能

## 联系信息

如有问题或建议，请联系开发团队。

## 许可证

此项目遵循MIT许可证。