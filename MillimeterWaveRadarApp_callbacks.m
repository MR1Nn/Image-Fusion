function MillimeterWaveRadarApp_callbacks(app)
    % 毫米波雷达上位机回调函数
    % 这个文件包含了所有GUI组件的回调函数

    % 全局变量存储
    persistent rawPhaseData unwrappedPhaseData filteredPhaseData
    persistent serialPortObj isConnected
    persistent firFilterCoeffs peakTimes
    
    % 初始化数据
    if isempty(rawPhaseData)
        rawPhaseData = [];
        unwrappedPhaseData = [];
        filteredPhaseData = [];
        serialPortObj = [];
        isConnected = false;
        firFilterCoeffs = [];
        peakTimes = [];
    end

    %% 菜单栏回调函数
    
    function OpenDataMenuItemSelected(app, event)
        % 打开数据文件
        [filename, pathname] = uigetfile({'*.mat;*.csv;*.txt', '数据文件 (*.mat, *.csv, *.txt)'}, ...
            '选择数据文件');
        if filename ~= 0
            fullpath = fullfile(pathname, filename);
            try
                if endsWith(filename, '.mat')
                    data = load(fullpath);
                    fieldnames_data = fieldnames(data);
                    if ~isempty(fieldnames_data)
                        rawPhaseData = data.(fieldnames_data{1});
                        updateStatus(app, '数据文件加载成功');
                        updatePlots(app);
                    end
                elseif endsWith(filename, '.csv')
                    rawPhaseData = readmatrix(fullpath);
                    updateStatus(app, 'CSV文件加载成功');
                    updatePlots(app);
                end
            catch ME
                uialert(app.UIFigure, ['加载文件失败: ' ME.message], '错误');
            end
        end
    end

    function SaveDataMenuItemSelected(app, event)
        % 保存数据
        [filename, pathname] = uiputfile({'*.mat', 'MAT文件 (*.mat)'}, ...
            '保存数据');
        if filename ~= 0
            fullpath = fullfile(pathname, filename);
            try
                save(fullpath, 'rawPhaseData', 'unwrappedPhaseData', 'filteredPhaseData');
                updateStatus(app, '数据保存成功');
            catch ME
                uialert(app.UIFigure, ['保存文件失败: ' ME.message], '错误');
            end
        end
    end

    function ExportCSVMenuItemSelected(app, event)
        % 导出CSV文件
        [filename, pathname] = uiputfile({'*.csv', 'CSV文件 (*.csv)'}, ...
            '导出CSV');
        if filename ~= 0
            fullpath = fullfile(pathname, filename);
            try
                % 创建时间轴
                if ~isempty(rawPhaseData)
                    timeAxis = (0:length(rawPhaseData)-1) / 1000; % 假设采样率1kHz
                    dataTable = table(timeAxis', rawPhaseData', ...
                        unwrappedPhaseData', filteredPhaseData', ...
                        'VariableNames', {'Time', 'RawPhase', 'UnwrappedPhase', 'FilteredPhase'});
                    writetable(dataTable, fullpath);
                    updateStatus(app, 'CSV导出成功');
                else
                    uialert(app.UIFigure, '没有数据可导出', '警告');
                end
            catch ME
                uialert(app.UIFigure, ['导出失败: ' ME.message], '错误');
            end
        end
    end

    function ExitMenuItemSelected(app, event)
        % 退出应用
        if isConnected && ~isempty(serialPortObj)
            disconnectFromDevice(app);
        end
        delete(app.UIFigure);
    end

    function LayoutConfigMenuItemSelected(app, event)
        % 布局配置菜单
        uialert(app.UIFigure, '布局配置功能已集成到控制面板中', '信息');
    end

    function DisplayModeMenuItemSelected(app, event)
        % 显示模式菜单
        uialert(app.UIFigure, '显示模式功能已集成到控制面板中', '信息');
    end

    function SignalProcessingMenuItemSelected(app, event)
        % 信号处理菜单
        uialert(app.UIFigure, '信号处理功能已集成到控制面板中', '信息');
    end

    function FIRFilterMenuItemSelected(app, event)
        % FIR滤波器菜单
        showFIRFilterDialog(app);
    end

    function PeakDetectionMenuItemSelected(app, event)
        % 峰值检测菜单
        showPeakDetectionDialog(app);
    end

    function AboutMenuItemSelected(app, event)
        % 关于菜单
        uialert(app.UIFigure, '毫米波雷达上位机 v1.0\n\n功能:\n- 实时数据显示\n- 相位解缠\n- FIR滤波\n- 峰值检测\n- 数据保存', '关于');
    end

    %% 工具栏回调函数

    function OpenToolClicked(app, event)
        OpenDataMenuItemSelected(app, event);
    end

    function SaveToolClicked(app, event)
        SaveDataMenuItemSelected(app, event);
    end

    function PlayToolClicked(app, event)
        ConnectButtonPushed(app, event);
    end

    function StopToolClicked(app, event)
        DisconnectButtonPushed(app, event);
    end

    %% 控制面板回调函数

    function ConnectButtonPushed(app, event)
        % 连接设备
        dataSource = app.DataSourceDropDown.Value;
        
        switch dataSource
            case '串口'
                connectToSerialPort(app);
            case '文件'
                OpenDataMenuItemSelected(app, event);
            case '模拟数据'
                generateSimulatedData(app);
        end
    end

    function DisconnectButtonPushed(app, event)
        % 断开连接
        disconnectFromDevice(app);
    end

    function ApplyLayoutButtonPushed(app, event)
        % 应用布局配置
        rows = app.RowsSpinner.Value;
        cols = app.ColsSpinner.Value;
        
        % 更新自定义显示区域的子图布局
        cla(app.CustomAxes);
        
        % 创建子图布局
        for i = 1:rows
            for j = 1:cols
                subplot(rows, cols, (i-1)*cols + j, 'Parent', app.CustomAxes);
                % 这里可以添加具体的绘图逻辑
            end
        end
        
        updateStatus(app, sprintf('布局已更新为 %dx%d', rows, cols));
    end

    function SubplotButtonPushed(app, event)
        % 子图显示模式
        app.DisplayModeDropDown.Value = '子图模式';
        updateDisplayMode(app);
    end

    function SeparateButtonPushed(app, event)
        % 独立显示模式
        app.DisplayModeDropDown.Value = '独立窗口';
        updateDisplayMode(app);
    end

    function FIRFilterButtonPushed(app, event)
        % FIR滤波处理
        if isempty(rawPhaseData)
            uialert(app.UIFigure, '请先加载数据', '警告');
            return;
        end
        
        showFIRFilterDialog(app);
    end

    function PeakDetectionButtonPushed(app, event)
        % 峰值检测
        if isempty(rawPhaseData)
            uialert(app.UIFigure, '请先加载数据', '警告');
            return;
        end
        
        showPeakDetectionDialog(app);
    end

    function PhaseUnwrapButtonPushed(app, event)
        % 相位解缠
        if isempty(rawPhaseData)
            uialert(app.UIFigure, '请先加载数据', '警告');
            return;
        end
        
        try
            unwrappedPhaseData = unwrap(rawPhaseData);
            updateStatus(app, '相位解缠完成');
            updatePlots(app);
        catch ME
            uialert(app.UIFigure, ['相位解缠失败: ' ME.message], '错误');
        end
    end

    function SaveCSVButtonPushed(app, event)
        % 保存CSV
        ExportCSVMenuItemSelected(app, event);
    end

    function SaveFigureButtonPushed(app, event)
        % 保存图像
        [filename, pathname] = uiputfile({'*.png;*.jpg;*.fig', '图像文件 (*.png, *.jpg, *.fig)'}, ...
            '保存图像');
        if filename ~= 0
            fullpath = fullfile(pathname, filename);
            try
                if endsWith(filename, '.fig')
                    savefig(app.UIFigure, fullpath);
                else
                    exportgraphics(app.UIFigure, fullpath);
                end
                updateStatus(app, '图像保存成功');
            catch ME
                uialert(app.UIFigure, ['保存图像失败: ' ME.message], '错误');
            end
        end
    end

    %% 辅助函数

    function updateStatus(app, message)
        % 更新状态显示
        app.StatusText.Text = message;
        drawnow;
    end

    function updatePlots(app)
        % 更新所有图表
        if ~isempty(rawPhaseData)
            % 创建时间轴
            timeAxis = (0:length(rawPhaseData)-1) / 1000;
            
            % 更新原始相位图
            plot(app.RawPhaseAxes, timeAxis, rawPhaseData, 'b-', 'LineWidth', 1.5);
            title(app.RawPhaseAxes, '原始相位数据');
            xlabel(app.RawPhaseAxes, '时间 (s)');
            ylabel(app.RawPhaseAxes, '相位 (rad)');
            grid(app.RawPhaseAxes, 'on');
            
            % 更新解缠相位图
            if ~isempty(unwrappedPhaseData)
                plot(app.UnwrappedPhaseAxes, timeAxis, unwrappedPhaseData, 'r-', 'LineWidth', 1.5);
                title(app.UnwrappedPhaseAxes, '解缠相位数据');
                xlabel(app.UnwrappedPhaseAxes, '时间 (s)');
                ylabel(app.UnwrappedPhaseAxes, '相位 (rad)');
                grid(app.UnwrappedPhaseAxes, 'on');
            end
            
            % 更新FIR滤波相位图
            if ~isempty(filteredPhaseData)
                plot(app.FIRFilteredPhaseAxes, timeAxis, filteredPhaseData, 'g-', 'LineWidth', 1.5);
                title(app.FIRFilteredPhaseAxes, 'FIR滤波相位数据');
                xlabel(app.FIRFilteredPhaseAxes, '时间 (s)');
                ylabel(app.FIRFilteredPhaseAxes, '相位 (rad)');
                grid(app.FIRFilteredPhaseAxes, 'on');
            end
        end
    end

    function updateDisplayMode(app)
        % 更新显示模式
        mode = app.DisplayModeDropDown.Value;
        updateStatus(app, sprintf('显示模式已切换为: %s', mode));
    end

    function connectToSerialPort(app)
        % 连接串口
        try
            % 这里需要根据实际的串口配置进行修改
            serialPortObj = serialport('COM3', 115200); % Windows示例
            % serialPortObj = serialport('/dev/ttyUSB0', 115200); % Linux示例
            
            configureCallback(serialPortObj, "terminator", @(src, event) serialDataCallback(app, src, event));
            isConnected = true;
            app.StatusText.Text = '串口已连接';
            app.ConnectButton.Enable = 'off';
            app.DisconnectButton.Enable = 'on';
        catch ME
            uialert(app.UIFigure, ['串口连接失败: ' ME.message], '错误');
        end
    end

    function disconnectFromDevice(app)
        % 断开设备连接
        if ~isempty(serialPortObj) && isvalid(serialPortObj)
            clear serialPortObj;
        end
        isConnected = false;
        app.StatusText.Text = '已断开连接';
        app.ConnectButton.Enable = 'on';
        app.DisconnectButton.Enable = 'off';
    end

    function generateSimulatedData(app)
        % 生成模拟数据
        try
            % 生成模拟的毫米波雷达相位数据
            fs = 1000; % 采样率 1kHz
            t = 0:1/fs:10; % 10秒数据
            
            % 模拟呼吸和心跳信号
            breathingFreq = 0.2; % 呼吸频率 0.2Hz
            heartbeatFreq = 1.2; % 心跳频率 1.2Hz
            
            rawPhaseData = 0.5 * sin(2*pi*breathingFreq*t) + ...
                           0.2 * sin(2*pi*heartbeatFreq*t) + ...
                           0.1 * randn(size(t)); % 添加噪声
            
            updateStatus(app, '模拟数据生成完成');
            updatePlots(app);
        catch ME
            uialert(app.UIFigure, ['生成模拟数据失败: ' ME.message], '错误');
        end
    end

    function serialDataCallback(app, src, event)
        % 串口数据回调函数
        try
            data = readline(src);
            % 解析接收到的数据并更新显示
            % 这里需要根据实际的数据格式进行解析
            updateStatus(app, '接收到数据');
        catch ME
            updateStatus(app, ['数据接收错误: ' ME.message]);
        end
    end

    function showFIRFilterDialog(app)
        % 显示FIR滤波器配置对话框
        prompt = {'滤波器长度:', '截止频率 (Hz):', '滤波器类型 (low/high/band):'};
        dlgtitle = 'FIR滤波器配置';
        dims = [1 35];
        definput = {'64', '50', 'low'};
        answer = inputdlg(prompt, dlgtitle, dims, definput);
        
        if ~isempty(answer)
            try
                filterLength = str2double(answer{1});
                cutoffFreq = str2double(answer{2});
                filterType = answer{3};
                
                % 设计FIR滤波器
                fs = 1000; % 采样率
                firFilterCoeffs = designfilt(filterType, 'FilterOrder', filterLength-1, ...
                    'CutoffFrequency', cutoffFreq, 'SampleRate', fs);
                
                % 应用滤波器
                if ~isempty(rawPhaseData)
                    filteredPhaseData = filter(firFilterCoeffs, rawPhaseData);
                    updateStatus(app, 'FIR滤波完成');
                    updatePlots(app);
                end
            catch ME
                uialert(app.UIFigure, ['FIR滤波失败: ' ME.message], '错误');
            end
        end
    end

    function showPeakDetectionDialog(app)
        % 显示峰值检测配置对话框
        prompt = {'最小峰值高度:', '最小峰值间距 (样本数):', '峰值检测方法 (findpeaks/peakdet):'};
        dlgtitle = '峰值检测配置';
        dims = [1 35];
        definput = {'0.1', '50', 'findpeaks'};
        answer = inputdlg(prompt, dlgtitle, dims, definput);
        
        if ~isempty(answer)
            try
                minPeakHeight = str2double(answer{1});
                minPeakDistance = str2double(answer{2});
                method = answer{3};
                
                % 选择要检测的数据
                if ~isempty(filteredPhaseData)
                    dataToAnalyze = filteredPhaseData;
                elseif ~isempty(unwrappedPhaseData)
                    dataToAnalyze = unwrappedPhaseData;
                else
                    dataToAnalyze = rawPhaseData;
                end
                
                % 峰值检测
                if strcmp(method, 'findpeaks')
                    [~, peakIndices] = findpeaks(dataToAnalyze, 'MinPeakHeight', minPeakHeight, ...
                        'MinPeakDistance', minPeakDistance);
                else
                    % 使用自定义峰值检测算法
                    peakIndices = customPeakDetection(dataToAnalyze, minPeakHeight, minPeakDistance);
                end
                
                % 计算峰值时间
                fs = 1000; % 采样率
                peakTimes = peakIndices / fs;
                
                updateStatus(app, sprintf('检测到 %d 个峰值', length(peakIndices)));
                
                % 在图上标记峰值
                timeAxis = (0:length(dataToAnalyze)-1) / fs;
                plot(app.PlotAxes, timeAxis, dataToAnalyze, 'b-', 'LineWidth', 1);
                hold(app.PlotAxes, 'on');
                plot(app.PlotAxes, peakTimes, dataToAnalyze(peakIndices), 'ro', 'MarkerSize', 8);
                hold(app.PlotAxes, 'off');
                title(app.PlotAxes, '峰值检测结果');
                xlabel(app.PlotAxes, '时间 (s)');
                ylabel(app.PlotAxes, '幅度');
                grid(app.PlotAxes, 'on');
                
            catch ME
                uialert(app.UIFigure, ['峰值检测失败: ' ME.message], '错误');
            end
        end
    end

    function peakIndices = customPeakDetection(data, minHeight, minDistance)
        % 自定义峰值检测算法
        peakIndices = [];
        n = length(data);
        
        for i = 2:n-1
            if data(i) > data(i-1) && data(i) > data(i+1) && data(i) > minHeight
                % 检查与已找到峰值的距离
                if isempty(peakIndices) || min(abs(peakIndices - i)) > minDistance
                    peakIndices = [peakIndices, i];
                end
            end
        end
    end

    %% 启动函数
    function startupFcn(app)
        % 应用启动时的初始化
        updateStatus(app, '应用已启动，等待连接...');
        
        % 设置默认值
        app.RowsSpinner.Value = 2;
        app.ColsSpinner.Value = 2;
        app.DisplayModeDropDown.Value = '子图模式';
        
        % 初始化图表
        cla(app.RawPhaseAxes);
        cla(app.UnwrappedPhaseAxes);
        cla(app.FIRFilteredPhaseAxes);
        cla(app.CustomAxes);
        cla(app.PlotAxes);
    end
end