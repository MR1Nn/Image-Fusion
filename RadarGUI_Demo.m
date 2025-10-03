%% 毫米波雷达上位机演示脚本
% 本脚本展示如何使用毫米波雷达上位机的各种功能

%% 清理工作空间
clear; clc; close all;

%% 1. 启动主应用程序
fprintf('=== 毫米波雷达上位机演示 ===\n\n');

% 启动主GUI应用程序
fprintf('1. 启动主应用程序...\n');
try
    app = MillimeterWaveRadarGUI;
    fprintf('   ✓ 主应用程序启动成功\n');
catch ME
    fprintf('   ✗ 主应用程序启动失败: %s\n', ME.message);
    return;
end

%% 2. 演示配置管理
fprintf('\n2. 演示配置管理功能...\n');

% 创建配置管理器
configMgr = ConfigManager('demo_config.mat');

% 设置一些配置参数
configMgr.set('Connection', 'COMPort', 'COM3');
configMgr.set('Connection', 'BaudRate', 230400);
configMgr.set('Display', 'PlotRows', 3);
configMgr.set('Display', 'PlotCols', 2);
configMgr.set('Filter', 'CutoffFreq', 100);

fprintf('   ✓ 配置参数设置完成\n');

% 保存配置
if configMgr.saveConfig()
    fprintf('   ✓ 配置保存成功\n');
else
    fprintf('   ✗ 配置保存失败\n');
end

%% 3. 演示数据处理功能
fprintf('\n3. 演示数据处理功能...\n');

% 生成模拟相位数据
t = 0:0.001:10;  % 10秒，1ms采样间隔
samplingRate = 1000;

% 创建复杂的相位信号
phaseSignal = 2*pi*0.5*t + 0.8*sin(2*pi*2*t) + 0.3*sin(2*pi*5*t) + 0.1*randn(size(t));

% 添加相位包装
wrappedPhase = mod(phaseSignal + pi, 2*pi) - pi;

fprintf('   ✓ 模拟相位数据生成完成\n');

% 使用相位处理工具
fprintf('   - 执行相位解缠...\n');
unwrappedPhase = PhaseProcessingUtils.advancedPhaseUnwrapping(wrappedPhase, 'standard');

% 设计和应用FIR滤波器
fprintf('   - 设计FIR滤波器...\n');
filterParams = struct();
filterParams.type = 'lowpass';
filterParams.order = 50;
filterParams.cutoff = 10;  % 10 Hz截止频率
filterParams.window = 'hamming';

filteredPhase = PhaseProcessingUtils.adaptiveFIRFilter(unwrappedPhase, samplingRate, filterParams);

fprintf('   ✓ 数据处理完成\n');

% 计算统计信息
stats = PhaseProcessingUtils.calculatePhaseStatistics(filteredPhase);
fprintf('   - 滤波后相位统计: 均值=%.3f, 标准差=%.3f\n', stats.mean, stats.std);

% 查找峰值
peakParams = struct();
peakParams.minPeakHeight = stats.mean + stats.std;
[peaks, peakTimes, peakInterval] = PhaseProcessingUtils.findPhasePeaks(filteredPhase, t, peakParams);
fprintf('   - 检测到 %d 个峰值，平均间隔: %.3f 秒\n', length(peaks), peakInterval);

%% 4. 演示绘图管理功能
fprintf('\n4. 演示绘图管理功能...\n');

% 创建独立的图形窗口来演示绘图功能
demoFig = figure('Name', '绘图管理演示', 'Position', [100, 100, 1200, 800]);

% 创建绘图管理器
plotMgr = PlotManager(demoFig);

% 设置2x2子图布局
plotMgr.setLayout(2, 2, 'subplot');
fprintf('   ✓ 设置2x2子图布局\n');

% 绘制不同的数据
% 子图1：原始包装相位
config1 = struct('title', '原始包装相位', 'xlabel', '时间 (s)', 'ylabel', '相位 (rad)', 'colormap', 'phase');
plotMgr.plotData(1, t, wrappedPhase, config1);

% 子图2：解缠后相位
config2 = struct('title', '解缠后相位', 'xlabel', '时间 (s)', 'ylabel', '相位 (rad)', 'colormap', 'phase');
plotMgr.plotData(2, t, unwrappedPhase, config2);

% 子图3：滤波后相位
config3 = struct('title', 'FIR滤波后相位', 'xlabel', '时间 (s)', 'ylabel', '相位 (rad)', 'colormap', 'phase');
plotMgr.plotData(3, t, filteredPhase, config3);

% 子图4：多组数据对比
dataCell = {{t, wrappedPhase, '包装相位'}, {t, unwrappedPhase, '解缠相位'}, {t, filteredPhase, '滤波相位'}};
config4 = struct('title', '相位数据对比', 'xlabel', '时间 (s)', 'ylabel', '相位 (rad)', 'colormap', 'rainbow');
plotMgr.plotMultipleData(4, dataCell, config4);

fprintf('   ✓ 绘制演示图像完成\n');

% 演示独立窗口模式
fprintf('   - 创建独立窗口模式...\n');
plotMgr.setLayout(2, 1, 'independent');
plotMgr.plotData(1, t, filteredPhase);
plotMgr.plotData(2, peakTimes, peaks);

fprintf('   ✓ 独立窗口创建完成\n');

%% 5. 演示数据管理功能
fprintf('\n5. 演示数据管理功能...\n');

% 创建雷达数据管理器（模拟模式）
dataManager = RadarDataManager('COM1', 115200);

% 设置数据回调函数
dataManager.setDataCallback(@(frame) fprintf('接收到数据帧 #%d\n', frame.frameNumber));

% 模拟数据接收（实际使用时会连接真实设备）
fprintf('   - 模拟数据接收...\n');
for i = 1:5
    % 创建模拟数据帧
    mockFrame = struct();
    mockFrame.frameNumber = i;
    mockFrame.timestamp = now;
    mockFrame.phaseData = wrappedPhase(1:100) + 0.1*randn(1,100);
    mockFrame.rawData = uint8(randi([0, 255], 1, 256));
    
    % 手动添加到缓冲区（模拟接收）
    dataManager.DataBuffer.add(mockFrame);
    dataManager.TotalFramesReceived = dataManager.TotalFramesReceived + 1;
end

% 获取统计信息
stats = dataManager.getStatistics();
fprintf('   ✓ 模拟接收了 %d 帧数据\n', stats.totalFramesReceived);

% 获取历史数据
[phaseHistory, timestamps] = dataManager.getPhaseDataHistory(3);
fprintf('   - 获取了 %d 帧历史数据\n', size(phaseHistory, 1));

%% 6. 演示数据导出功能
fprintf('\n6. 演示数据导出功能...\n');

% 准备导出数据
metadata = struct();
metadata.samplingRate = samplingRate;
metadata.filterParams = filterParams;
metadata.processingTime = datestr(now);

exportData = PhaseProcessingUtils.prepareExportData(wrappedPhase, unwrappedPhase, filteredPhase, t, metadata);

% 导出为MAT文件
try
    save('demo_radar_data.mat', '-struct', 'exportData');
    fprintf('   ✓ 数据导出为MAT文件成功\n');
catch ME
    fprintf('   ✗ MAT文件导出失败: %s\n', ME.message);
end

% 导出为CSV文件
try
    csvData = [t(:), wrappedPhase(:), unwrappedPhase(:), filteredPhase(:)];
    headers = {'Time(s)', 'WrappedPhase(rad)', 'UnwrappedPhase(rad)', 'FilteredPhase(rad)'};
    
    % 写入CSV文件
    fid = fopen('demo_radar_data.csv', 'w');
    fprintf(fid, '%s,%s,%s,%s\n', headers{:});
    fclose(fid);
    
    writematrix(csvData, 'demo_radar_data.csv', 'WriteMode', 'append');
    fprintf('   ✓ 数据导出为CSV文件成功\n');
catch ME
    fprintf('   ✗ CSV文件导出失败: %s\n', ME.message);
end

%% 7. 频谱分析演示
fprintf('\n7. 演示频谱分析功能...\n');

% 计算FFT
[frequency, magnitude, phase_spectrum] = PhaseProcessingUtils.phaseFFT(filteredPhase, samplingRate);

% 创建频谱图
spectrumFig = figure('Name', '频谱分析', 'Position', [200, 200, 800, 600]);

subplot(2,1,1);
plot(frequency, 20*log10(magnitude));
title('幅度谱');
xlabel('频率 (Hz)');
ylabel('幅度 (dB)');
grid on;

subplot(2,1,2);
plot(frequency, phase_spectrum);
title('相位谱');
xlabel('频率 (Hz)');
ylabel('相位 (rad)');
grid on;

fprintf('   ✓ 频谱分析完成\n');

%% 8. 性能测试
fprintf('\n8. 执行性能测试...\n');

% 测试大数据量处理性能
largeData = randn(1, 100000);  % 10万个数据点

tic;
largeUnwrapped = PhaseProcessingUtils.advancedPhaseUnwrapping(largeData);
unwrapTime = toc;

tic;
largeFiltered = PhaseProcessingUtils.adaptiveFIRFilter(largeUnwrapped, samplingRate, filterParams);
filterTime = toc;

fprintf('   - 10万点相位解缠耗时: %.3f 秒\n', unwrapTime);
fprintf('   - 10万点FIR滤波耗时: %.3f 秒\n', filterTime);
fprintf('   ✓ 性能测试完成\n');

%% 9. 清理和总结
fprintf('\n9. 演示总结...\n');

fprintf('=== 演示完成 ===\n');
fprintf('主要功能演示:\n');
fprintf('  ✓ 主应用程序界面\n');
fprintf('  ✓ 配置管理系统\n');
fprintf('  ✓ 相位数据处理 (解缠、滤波)\n');
fprintf('  ✓ 灵活的图像显示管理\n');
fprintf('  ✓ 数据通信管理框架\n');
fprintf('  ✓ 数据导出功能\n');
fprintf('  ✓ 频谱分析\n');
fprintf('  ✓ 性能测试\n');

fprintf('\n生成的文件:\n');
fprintf('  - demo_config.mat (配置文件)\n');
fprintf('  - demo_radar_data.mat (数据文件)\n');
fprintf('  - demo_radar_data.csv (CSV数据文件)\n');

fprintf('\n注意事项:\n');
fprintf('  - 实际使用时需要连接真实的毫米波雷达设备\n');
fprintf('  - 根据具体硬件调整通信协议和数据格式\n');
fprintf('  - 可根据需要扩展信号处理算法\n');
fprintf('  - 建议在实际部署前进行充分测试\n');

%% 用户交互
fprintf('\n按任意键关闭演示窗口...\n');
pause;

% 清理资源
try
    close(demoFig);
    close(spectrumFig);
    fprintf('演示窗口已关闭\n');
catch
    % 忽略关闭错误
end

fprintf('\n=== 演示结束 ===\n');