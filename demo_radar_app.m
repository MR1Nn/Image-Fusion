function demo_radar_app()
    % 毫米波雷达上位机演示脚本
    % 此脚本演示如何使用毫米波雷达上位机的各种功能
    
    fprintf('=== 毫米波雷达上位机演示 ===\n\n');
    
    % 检查MATLAB版本
    if verLessThan('matlab', '9.5')
        fprintf('错误: 此应用需要MATLAB R2018b或更高版本\n');
        return;
    end
    
    fprintf('1. 启动应用...\n');
    app = MillimeterWaveRadarApp;
    
    % 等待应用完全加载
    pause(2);
    
    fprintf('2. 生成模拟数据...\n');
    % 模拟生成毫米波雷达数据
    generateDemoData(app);
    
    fprintf('3. 演示信号处理功能...\n');
    % 演示相位解缠
    fprintf('   - 执行相位解缠\n');
    app.PhaseUnwrapButtonPushed(app, []);
    pause(1);
    
    % 演示FIR滤波
    fprintf('   - 执行FIR滤波\n');
    app.FIRFilterButtonPushed(app, []);
    pause(1);
    
    % 演示峰值检测
    fprintf('   - 执行峰值检测\n');
    app.PeakDetectionButtonPushed(app, []);
    pause(1);
    
    fprintf('4. 演示布局配置...\n');
    % 更改布局
    app.RowsSpinner.Value = 3;
    app.ColsSpinner.Value = 2;
    app.ApplyLayoutButtonPushed(app, []);
    pause(1);
    
    fprintf('5. 演示数据保存...\n');
    % 保存CSV
    fprintf('   - 保存CSV数据\n');
    app.SaveCSVButtonPushed(app, []);
    pause(1);
    
    fprintf('6. 演示完成!\n');
    fprintf('   您现在可以:\n');
    fprintf('   - 切换不同的标签页查看处理结果\n');
    fprintf('   - 尝试不同的布局配置\n');
    fprintf('   - 修改信号处理参数\n');
    fprintf('   - 保存数据和图像\n\n');
    
    fprintf('提示: 关闭应用窗口即可退出演示\n');
end

function generateDemoData(app)
    % 生成演示数据
    try
        % 生成模拟的毫米波雷达相位数据
        fs = 1000; % 采样率 1kHz
        t = 0:1/fs:10; % 10秒数据
        
        % 模拟呼吸和心跳信号
        breathingFreq = 0.2; % 呼吸频率 0.2Hz
        heartbeatFreq = 1.2; % 心跳频率 1.2Hz
        
        % 生成原始相位数据
        rawPhaseData = 0.5 * sin(2*pi*breathingFreq*t) + ...
                       0.2 * sin(2*pi*heartbeatFreq*t) + ...
                       0.1 * randn(size(t)); % 添加噪声
        
        % 模拟相位跳跃（需要解缠的情况）
        jumpIndices = [2000, 5000, 8000];
        for i = 1:length(jumpIndices)
            if jumpIndices(i) < length(rawPhaseData)
                rawPhaseData(jumpIndices(i):end) = rawPhaseData(jumpIndices(i):end) + 2*pi;
            end
        end
        
        % 将数据存储到应用的全局变量中
        % 注意: 这里需要访问应用的内部数据结构
        % 在实际应用中，这些数据会通过回调函数处理
        
        fprintf('   模拟数据生成完成:\n');
        fprintf('   - 采样率: %d Hz\n', fs);
        fprintf('   - 数据长度: %d 样本\n', length(rawPhaseData));
        fprintf('   - 时间长度: %.1f 秒\n', length(rawPhaseData)/fs);
        fprintf('   - 包含呼吸信号 (%.1f Hz) 和心跳信号 (%.1f Hz)\n', breathingFreq, heartbeatFreq);
        
    catch ME
        fprintf('生成演示数据失败: %s\n', ME.message);
    end
end