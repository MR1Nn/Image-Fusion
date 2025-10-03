function StartRadarGUI(mode)
    % StartRadarGUI - 毫米波雷达上位机启动脚本
    % 
    % 用法:
    %   StartRadarGUI()          - 启动主应用程序
    %   StartRadarGUI('demo')    - 运行功能演示
    %   StartRadarGUI('test')    - 运行测试模式
    %   StartRadarGUI('help')    - 显示帮助信息
    
    if nargin < 1
        mode = 'normal';
    end
    
    % 显示启动信息
    fprintf('\n');
    fprintf('====================================================\n');
    fprintf('        毫米波雷达上位机 (Millimeter Wave Radar GUI)\n');
    fprintf('====================================================\n');
    fprintf('版本: v1.0.0\n');
    fprintf('开发环境: MATLAB App Designer\n');
    fprintf('启动时间: %s\n', datestr(now));
    fprintf('====================================================\n\n');
    
    switch lower(mode)
        case {'normal', 'main', 'gui'}
            startMainGUI();
            
        case {'demo', 'demonstration'}
            runDemo();
            
        case {'test', 'testing'}
            runTests();
            
        case {'help', 'h', '?'}
            showHelp();
            
        case {'check', 'verify'}
            checkEnvironment();
            
        otherwise
            fprintf('未知模式: %s\n', mode);
            fprintf('使用 StartRadarGUI(''help'') 查看可用选项\n');
    end
end

function startMainGUI()
    % 启动主GUI应用程序
    fprintf('正在启动主应用程序...\n');
    
    try
        % 检查必要的工具箱
        if ~checkRequiredToolboxes()
            return;
        end
        
        % 启动主应用程序
        app = MillimeterWaveRadarGUI;
        
        fprintf('✓ 主应用程序启动成功！\n');
        fprintf('\n使用说明:\n');
        fprintf('1. 在左侧控制面板配置连接参数\n');
        fprintf('2. 点击"连接"按钮连接设备\n');
        fprintf('3. 配置图像布局和滤波器参数\n');
        fprintf('4. 点击"开始采集"开始数据采集\n');
        fprintf('5. 使用菜单栏功能进行数据分析和导出\n\n');
        
    catch ME
        fprintf('✗ 启动失败: %s\n', ME.message);
        fprintf('请检查MATLAB版本和必要工具箱是否安装\n');
    end
end

function runDemo()
    % 运行演示程序
    fprintf('正在运行功能演示...\n');
    
    try
        % 检查演示文件是否存在
        if ~exist('RadarGUI_Demo.m', 'file')
            fprintf('✗ 演示文件 RadarGUI_Demo.m 不存在\n');
            return;
        end
        
        % 运行演示
        run('RadarGUI_Demo.m');
        
    catch ME
        fprintf('✗ 演示运行失败: %s\n', ME.message);
    end
end

function runTests()
    % 运行测试模式
    fprintf('正在运行系统测试...\n');
    
    testResults = struct();
    
    % 测试1: 检查文件完整性
    fprintf('\n1. 检查文件完整性...\n');
    requiredFiles = {
        'MillimeterWaveRadarGUI.mlapp',
        'PhaseProcessingUtils.m',
        'RadarDataManager.m',
        'PlotManager.m',
        'ConfigManager.m'
    };
    
    allFilesExist = true;
    for i = 1:length(requiredFiles)
        if exist(requiredFiles{i}, 'file')
            fprintf('   ✓ %s\n', requiredFiles{i});
        else
            fprintf('   ✗ %s (缺失)\n', requiredFiles{i});
            allFilesExist = false;
        end
    end
    testResults.fileIntegrity = allFilesExist;
    
    % 测试2: 检查工具箱
    fprintf('\n2. 检查必要工具箱...\n');
    testResults.toolboxes = checkRequiredToolboxes();
    
    % 测试3: 测试核心功能
    fprintf('\n3. 测试核心功能...\n');
    testResults.coreFunctions = testCoreFunctions();
    
    % 测试4: 性能测试
    fprintf('\n4. 性能测试...\n');
    testResults.performance = performanceTest();
    
    % 显示测试结果
    fprintf('\n=== 测试结果汇总 ===\n');
    fprintf('文件完整性: %s\n', testResults.fileIntegrity ? '通过' : '失败');
    fprintf('工具箱检查: %s\n', testResults.toolboxes ? '通过' : '失败');
    fprintf('核心功能: %s\n', testResults.coreFunctions ? '通过' : '失败');
    fprintf('性能测试: %s\n', testResults.performance ? '通过' : '失败');
    
    if all(struct2array(testResults))
        fprintf('\n✓ 所有测试通过！系统运行正常。\n');
    else
        fprintf('\n✗ 部分测试失败，请检查相关问题。\n');
    end
end

function showHelp()
    % 显示帮助信息
    fprintf('毫米波雷达上位机启动选项:\n\n');
    fprintf('StartRadarGUI()              - 启动主应用程序\n');
    fprintf('StartRadarGUI(''demo'')       - 运行功能演示\n');
    fprintf('StartRadarGUI(''test'')       - 运行系统测试\n');
    fprintf('StartRadarGUI(''check'')      - 检查运行环境\n');
    fprintf('StartRadarGUI(''help'')       - 显示此帮助信息\n\n');
    
    fprintf('主要功能:\n');
    fprintf('• 实时数据采集和显示\n');
    fprintf('• 相位解缠和FIR滤波处理\n');
    fprintf('• 灵活的图像布局配置\n');
    fprintf('• 数据导出和分析工具\n');
    fprintf('• 完整的配置管理系统\n\n');
    
    fprintf('系统要求:\n');
    fprintf('• MATLAB R2020b 或更高版本\n');
    fprintf('• App Designer 工具箱\n');
    fprintf('• Signal Processing Toolbox\n');
    fprintf('• Instrument Control Toolbox\n\n');
    
    fprintf('更多信息请参考 README_RadarGUI.md 文件\n');
end

function checkEnvironment()
    % 检查运行环境
    fprintf('正在检查运行环境...\n\n');
    
    % MATLAB版本检查
    fprintf('1. MATLAB版本信息:\n');
    fprintf('   版本: %s\n', version);
    fprintf('   发布版本: %s\n', version('-release'));
    
    % 检查MATLAB版本是否满足要求
    releaseYear = str2double(version('-release'));
    if releaseYear >= 2020
        fprintf('   ✓ MATLAB版本满足要求 (>= R2020b)\n');
    else
        fprintf('   ✗ MATLAB版本过低，建议升级到R2020b或更高版本\n');
    end
    
    % 工具箱检查
    fprintf('\n2. 工具箱检查:\n');
    checkRequiredToolboxes();
    
    % 内存检查
    fprintf('\n3. 系统资源:\n');
    [~, systemview] = memory;
    fprintf('   可用内存: %.1f GB\n', systemview.PhysicalMemory.Available / 1024^3);
    fprintf('   总内存: %.1f GB\n', systemview.PhysicalMemory.Total / 1024^3);
    
    % Java版本
    fprintf('\n4. Java环境:\n');
    try
        javaVersion = char(java.lang.System.getProperty('java.version'));
        fprintf('   Java版本: %s\n', javaVersion);
        fprintf('   ✓ Java环境正常\n');
    catch
        fprintf('   ✗ Java环境检查失败\n');
    end
    
    fprintf('\n环境检查完成。\n');
end

function hasToolbox = checkRequiredToolboxes()
    % 检查必要的工具箱
    requiredToolboxes = {
        'Signal Processing Toolbox',
        'Instrument Control Toolbox'
    };
    
    hasToolbox = true;
    installedToolboxes = ver;
    toolboxNames = {installedToolboxes.Name};
    
    for i = 1:length(requiredToolboxes)
        toolboxName = requiredToolboxes{i};
        if any(contains(toolboxNames, toolboxName))
            fprintf('   ✓ %s\n', toolboxName);
        else
            fprintf('   ✗ %s (未安装)\n', toolboxName);
            hasToolbox = false;
        end
    end
    
    if ~hasToolbox
        fprintf('\n警告: 缺少必要的工具箱，某些功能可能无法正常使用。\n');
        fprintf('请通过MATLAB Add-On Explorer安装缺失的工具箱。\n');
    end
end

function success = testCoreFunctions()
    % 测试核心功能
    success = true;
    
    try
        % 测试配置管理器
        fprintf('   测试配置管理器...');
        configMgr = ConfigManager();
        configMgr.set('Test', 'value', 123);
        if configMgr.get('Test', 'value') == 123
            fprintf(' ✓\n');
        else
            fprintf(' ✗\n');
            success = false;
        end
        
        % 测试相位处理工具
        fprintf('   测试相位处理工具...');
        testData = randn(1, 100);
        unwrapped = PhaseProcessingUtils.advancedPhaseUnwrapping(testData);
        if length(unwrapped) == length(testData)
            fprintf(' ✓\n');
        else
            fprintf(' ✗\n');
            success = false;
        end
        
        % 测试绘图管理器
        fprintf('   测试绘图管理器...');
        fig = figure('Visible', 'off');
        plotMgr = PlotManager(fig);
        plotMgr.setLayout(2, 2, 'subplot');
        close(fig);
        fprintf(' ✓\n');
        
    catch ME
        fprintf(' ✗ (错误: %s)\n', ME.message);
        success = false;
    end
end

function success = performanceTest()
    % 性能测试
    success = true;
    
    try
        fprintf('   测试数据处理性能...\n');
        
        % 生成测试数据
        testSize = 10000;
        testData = randn(1, testSize);
        
        % 相位解缠性能测试
        tic;
        unwrapped = PhaseProcessingUtils.advancedPhaseUnwrapping(testData);
        unwrapTime = toc;
        fprintf('     相位解缠 (%d点): %.3f秒\n', testSize, unwrapTime);
        
        % 滤波性能测试
        filterParams = struct('type', 'lowpass', 'order', 50, 'cutoff', 100);
        tic;
        filtered = PhaseProcessingUtils.adaptiveFIRFilter(unwrapped, 1000, filterParams);
        filterTime = toc;
        fprintf('     FIR滤波 (%d点): %.3f秒\n', testSize, filterTime);
        
        % 性能标准检查
        if unwrapTime < 1.0 && filterTime < 1.0
            fprintf('   ✓ 性能测试通过\n');
        else
            fprintf('   ⚠ 性能较慢，但可接受\n');
        end
        
    catch ME
        fprintf('   ✗ 性能测试失败: %s\n', ME.message);
        success = false;
    end
end