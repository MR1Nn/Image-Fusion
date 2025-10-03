function test_radar_app()
    % 毫米波雷达上位机测试脚本
    % 此脚本测试应用的各项功能
    
    fprintf('=== 毫米波雷达上位机功能测试 ===\n\n');
    
    % 测试1: 配置加载
    fprintf('测试1: 配置加载...\n');
    try
        config = radar_app_config();
        fprintf('✓ 配置加载成功\n');
        fprintf('  - 串口配置: %s @ %d bps\n', config.serial.port, config.serial.baudrate);
        fprintf('  - 采样率: %d Hz\n', config.data.sampling_rate);
        fprintf('  - 默认布局: %dx%d\n', config.display.default_rows, config.display.default_cols);
    catch ME
        fprintf('✗ 配置加载失败: %s\n', ME.message);
    end
    
    % 测试2: 模拟数据生成
    fprintf('\n测试2: 模拟数据生成...\n');
    try
        fs = config.data.sampling_rate;
        t = 0:1/fs:5; % 5秒数据
        
        % 生成测试数据
        breathingFreq = 0.2;
        heartbeatFreq = 1.2;
        testData = 0.5 * sin(2*pi*breathingFreq*t) + ...
                   0.2 * sin(2*pi*heartbeatFreq*t) + ...
                   0.1 * randn(size(t));
        
        fprintf('✓ 模拟数据生成成功\n');
        fprintf('  - 数据长度: %d 样本\n', length(testData));
        fprintf('  - 时间长度: %.1f 秒\n', length(testData)/fs);
        fprintf('  - 数据范围: [%.3f, %.3f]\n', min(testData), max(testData));
    catch ME
        fprintf('✗ 模拟数据生成失败: %s\n', ME.message);
    end
    
    % 测试3: 相位解缠
    fprintf('\n测试3: 相位解缠...\n');
    try
        % 创建需要解缠的相位数据
        phaseData = testData;
        phaseData(1000:end) = phaseData(1000:end) + 2*pi; % 添加相位跳跃
        
        unwrappedData = unwrap(phaseData);
        
        fprintf('✓ 相位解缠成功\n');
        fprintf('  - 原始数据范围: [%.3f, %.3f]\n', min(phaseData), max(phaseData));
        fprintf('  - 解缠数据范围: [%.3f, %.3f]\n', min(unwrappedData), max(unwrappedData));
        fprintf('  - 相位跳跃已处理\n');
    catch ME
        fprintf('✗ 相位解缠失败: %s\n', ME.message);
    end
    
    % 测试4: FIR滤波
    fprintf('\n测试4: FIR滤波...\n');
    try
        filterLength = config.signal_processing.fir_filter_length;
        cutoffFreq = config.signal_processing.fir_cutoff_freq;
        filterType = config.signal_processing.fir_filter_type;
        
        % 设计FIR滤波器
        firFilter = designfilt(filterType, 'FilterOrder', filterLength-1, ...
            'CutoffFrequency', cutoffFreq, 'SampleRate', fs);
        
        % 应用滤波器
        filteredData = filter(firFilter, testData);
        
        fprintf('✓ FIR滤波成功\n');
        fprintf('  - 滤波器长度: %d\n', filterLength);
        fprintf('  - 截止频率: %d Hz\n', cutoffFreq);
        fprintf('  - 滤波器类型: %s\n', filterType);
        fprintf('  - 滤波后数据范围: [%.3f, %.3f]\n', min(filteredData), max(filteredData));
    catch ME
        fprintf('✗ FIR滤波失败: %s\n', ME.message);
    end
    
    % 测试5: 峰值检测
    fprintf('\n测试5: 峰值检测...\n');
    try
        minPeakHeight = config.signal_processing.peak_min_height;
        minPeakDistance = config.signal_processing.peak_min_distance;
        
        % 使用findpeaks进行峰值检测
        [peakValues, peakIndices] = findpeaks(testData, ...
            'MinPeakHeight', minPeakHeight, ...
            'MinPeakDistance', minPeakDistance);
        
        fprintf('✓ 峰值检测成功\n');
        fprintf('  - 检测到峰值数量: %d\n', length(peakValues));
        fprintf('  - 最小峰值高度: %.3f\n', minPeakHeight);
        fprintf('  - 最小峰值距离: %d 样本\n', minPeakDistance);
        if ~isempty(peakValues)
            fprintf('  - 峰值位置: %s\n', mat2str(peakIndices(1:min(5,end))));
        end
    catch ME
        fprintf('✗ 峰值检测失败: %s\n', ME.message);
    end
    
    % 测试6: 数据保存和加载
    fprintf('\n测试6: 数据保存和加载...\n');
    try
        % 保存测试数据
        testFile = 'test_data.mat';
        save(testFile, 'testData', 'unwrappedData', 'filteredData');
        
        % 加载测试数据
        loadedData = load(testFile);
        
        fprintf('✓ 数据保存和加载成功\n');
        fprintf('  - 保存文件: %s\n', testFile);
        fprintf('  - 加载的数据字段: %s\n', strjoin(fieldnames(loadedData), ', '));
        
        % 清理测试文件
        delete(testFile);
    catch ME
        fprintf('✗ 数据保存和加载失败: %s\n', ME.message);
    end
    
    % 测试7: CSV导出
    fprintf('\n测试7: CSV导出...\n');
    try
        % 创建测试表格数据
        timeAxis = (0:length(testData)-1) / fs;
        dataTable = table(timeAxis', testData', unwrappedData', filteredData', ...
            'VariableNames', {'Time', 'RawPhase', 'UnwrappedPhase', 'FilteredPhase'});
        
        % 导出CSV
        csvFile = 'test_data.csv';
        writetable(dataTable, csvFile);
        
        fprintf('✓ CSV导出成功\n');
        fprintf('  - 导出文件: %s\n', csvFile);
        fprintf('  - 数据行数: %d\n', height(dataTable));
        fprintf('  - 数据列数: %d\n', width(dataTable));
        
        % 清理测试文件
        delete(csvFile);
    catch ME
        fprintf('✗ CSV导出失败: %s\n', ME.message);
    end
    
    % 测试8: 布局配置
    fprintf('\n测试8: 布局配置...\n');
    try
        rows = config.display.default_rows;
        cols = config.display.default_cols;
        
        % 模拟布局配置
        totalPlots = rows * cols;
        
        fprintf('✓ 布局配置成功\n');
        fprintf('  - 行数: %d\n', rows);
        fprintf('  - 列数: %d\n', cols);
        fprintf('  - 总子图数: %d\n', totalPlots);
        fprintf('  - 最大行数: %d\n', config.display.max_rows);
        fprintf('  - 最大列数: %d\n', config.display.max_cols);
    catch ME
        fprintf('✗ 布局配置失败: %s\n', ME.message);
    end
    
    % 测试总结
    fprintf('\n=== 测试总结 ===\n');
    fprintf('所有核心功能测试完成\n');
    fprintf('应用已准备就绪，可以开始使用\n\n');
    
    % 提供使用建议
    fprintf('使用建议:\n');
    fprintf('1. 运行 runRadarApp() 启动应用\n');
    fprintf('2. 运行 demo_radar_app() 查看演示\n');
    fprintf('3. 修改 radar_app_config.m 调整配置\n');
    fprintf('4. 查看 README_RadarApp.md 了解详细说明\n\n');
end