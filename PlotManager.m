classdef PlotManager < handle
    % PlotManager - 图像管理器
    % 负责管理多种图像显示模式：子图、独立窗口、自定义布局等
    
    properties (Access = private)
        ParentContainer         % 父容器
        PlotHandles = {}        % 图像句柄数组
        FigureHandles = {}      % 独立窗口句柄数组
        CurrentMode = 'subplot' % 当前显示模式
        CurrentLayout = [2, 2]  % 当前布局 [行数, 列数]
        PlotConfigs = {}        % 图像配置数组
        ColorMaps = {}          % 颜色映射
        IsRealTime = false      % 实时更新标志
    end
    
    properties (Access = public)
        % 显示模式选项
        DisplayModes = {'subplot', 'independent', 'tabbed', 'overlay'}
        
        % 默认图像配置
        DefaultPlotConfig = struct(...
            'title', '', ...
            'xlabel', '时间 (s)', ...
            'ylabel', '幅值', ...
            'xlim', [], ...
            'ylim', [], ...
            'grid', true, ...
            'legend', {{}}, ...
            'colormap', 'default', ...
            'lineWidth', 1.5, ...
            'markerSize', 6, ...
            'fontSize', 10 ...
        );
        
        % 预定义的颜色方案
        ColorSchemes = struct(...
            'default', [0 0.4470 0.7410; 0.8500 0.3250 0.0980; 0.9290 0.6940 0.1250], ...
            'phase', [0.2 0.6 0.8; 0.8 0.2 0.4; 0.4 0.8 0.2], ...
            'rainbow', lines(7), ...
            'grayscale', gray(8) ...
        );
    end
    
    events
        PlotUpdated             % 图像更新事件
        LayoutChanged           % 布局改变事件
        ConfigChanged           % 配置改变事件
    end
    
    methods
        function obj = PlotManager(parentContainer)
            % 构造函数
            if nargin >= 1
                obj.ParentContainer = parentContainer;
            end
            
            % 初始化默认配置
            obj.initializeDefaultConfigs();
        end
        
        function success = setLayout(obj, rows, cols, mode)
            % 设置图像布局
            % 输入:
            %   rows - 行数
            %   cols - 列数  
            %   mode - 显示模式 ('subplot', 'independent', 'tabbed', 'overlay')
            
            success = false;
            
            try
                % 验证输入参数
                if rows < 1 || cols < 1 || rows > 6 || cols > 6
                    error('行数和列数必须在1-6之间');
                end
                
                if nargin >= 4 && ~ismember(mode, obj.DisplayModes)
                    error('不支持的显示模式: %s', mode);
                end
                
                % 清除现有图像
                obj.clearAllPlots();
                
                % 更新布局参数
                obj.CurrentLayout = [rows, cols];
                if nargin >= 4
                    obj.CurrentMode = mode;
                end
                
                % 创建新的图像布局
                switch obj.CurrentMode
                    case 'subplot'
                        obj.createSubplotLayout();
                    case 'independent'
                        obj.createIndependentWindows();
                    case 'tabbed'
                        obj.createTabbedLayout();
                    case 'overlay'
                        obj.createOverlayLayout();
                end
                
                success = true;
                
                % 触发布局改变事件
                notify(obj, 'LayoutChanged');
                
            catch ME
                fprintf('设置布局失败: %s\n', ME.message);
            end
        end
        
        function success = plotData(obj, plotIndex, xData, yData, config)
            % 在指定位置绘制数据
            % 输入:
            %   plotIndex - 图像索引 (1-based)
            %   xData - X轴数据
            %   yData - Y轴数据
            %   config - 图像配置结构体（可选）
            
            success = false;
            
            try
                % 验证图像索引
                totalPlots = obj.CurrentLayout(1) * obj.CurrentLayout(2);
                if plotIndex < 1 || plotIndex > totalPlots
                    error('图像索引超出范围: %d', plotIndex);
                end
                
                % 获取图像句柄
                if length(obj.PlotHandles) < plotIndex || isempty(obj.PlotHandles{plotIndex})
                    error('图像句柄不存在: %d', plotIndex);
                end
                
                ax = obj.PlotHandles{plotIndex};
                
                % 使用默认配置或用户提供的配置
                if nargin < 5
                    config = obj.PlotConfigs{plotIndex};
                else
                    % 合并用户配置和默认配置
                    config = obj.mergeConfigs(obj.PlotConfigs{plotIndex}, config);
                    obj.PlotConfigs{plotIndex} = config;
                end
                
                % 绘制数据
                hold(ax, 'on');
                
                if isempty(xData)
                    xData = 1:length(yData);
                end
                
                % 选择颜色
                colorScheme = obj.ColorSchemes.(config.colormap);
                if size(colorScheme, 1) >= plotIndex
                    plotColor = colorScheme(plotIndex, :);
                else
                    plotColor = colorScheme(mod(plotIndex-1, size(colorScheme, 1)) + 1, :);
                end
                
                % 绘制线条
                plot(ax, xData, yData, 'Color', plotColor, ...
                    'LineWidth', config.lineWidth, 'MarkerSize', config.markerSize);
                
                % 应用配置
                obj.applyPlotConfig(ax, config);
                
                hold(ax, 'off');
                
                success = true;
                
                % 触发图像更新事件
                notify(obj, 'PlotUpdated');
                
            catch ME
                fprintf('绘制数据失败: %s\n', ME.message);
            end
        end
        
        function success = plotMultipleData(obj, plotIndex, dataCell, config)
            % 在同一图像中绘制多组数据
            % 输入:
            %   plotIndex - 图像索引
            %   dataCell - 数据单元数组 {{x1,y1}, {x2,y2}, ...}
            %   config - 图像配置
            
            success = false;
            
            try
                % 验证输入
                if ~iscell(dataCell)
                    error('数据必须是单元数组格式');
                end
                
                % 获取图像句柄
                totalPlots = obj.CurrentLayout(1) * obj.CurrentLayout(2);
                if plotIndex < 1 || plotIndex > totalPlots
                    error('图像索引超出范围: %d', plotIndex);
                end
                
                ax = obj.PlotHandles{plotIndex};
                
                % 使用配置
                if nargin < 3
                    config = obj.PlotConfigs{plotIndex};
                end
                
                % 清除现有内容
                cla(ax);
                hold(ax, 'on');
                
                % 获取颜色方案
                colorScheme = obj.ColorSchemes.(config.colormap);
                
                % 绘制每组数据
                legendEntries = {};
                for i = 1:length(dataCell)
                    data = dataCell{i};
                    
                    if length(data) >= 2
                        xData = data{1};
                        yData = data{2};
                        
                        if isempty(xData)
                            xData = 1:length(yData);
                        end
                        
                        % 选择颜色
                        colorIdx = mod(i-1, size(colorScheme, 1)) + 1;
                        plotColor = colorScheme(colorIdx, :);
                        
                        % 绘制
                        plot(ax, xData, yData, 'Color', plotColor, ...
                            'LineWidth', config.lineWidth, 'MarkerSize', config.markerSize);
                        
                        % 添加图例条目
                        if length(data) >= 3
                            legendEntries{end+1} = data{3};
                        else
                            legendEntries{end+1} = sprintf('数据 %d', i);
                        end
                    end
                end
                
                % 应用配置
                config.legend = legendEntries;
                obj.applyPlotConfig(ax, config);
                
                hold(ax, 'off');
                
                success = true;
                
            catch ME
                fprintf('绘制多组数据失败: %s\n', ME.message);
            end
        end
        
        function success = updatePlotConfig(obj, plotIndex, config)
            % 更新图像配置
            success = false;
            
            try
                totalPlots = obj.CurrentLayout(1) * obj.CurrentLayout(2);
                if plotIndex < 1 || plotIndex > totalPlots
                    error('图像索引超出范围: %d', plotIndex);
                end
                
                % 合并配置
                obj.PlotConfigs{plotIndex} = obj.mergeConfigs(obj.PlotConfigs{plotIndex}, config);
                
                % 应用配置到图像
                if length(obj.PlotHandles) >= plotIndex && ~isempty(obj.PlotHandles{plotIndex})
                    obj.applyPlotConfig(obj.PlotHandles{plotIndex}, obj.PlotConfigs{plotIndex});
                end
                
                success = true;
                
                % 触发配置改变事件
                notify(obj, 'ConfigChanged');
                
            catch ME
                fprintf('更新图像配置失败: %s\n', ME.message);
            end
        end
        
        function clearPlot(obj, plotIndex)
            % 清除指定图像
            try
                if plotIndex <= length(obj.PlotHandles) && ~isempty(obj.PlotHandles{plotIndex})
                    cla(obj.PlotHandles{plotIndex});
                end
            catch ME
                fprintf('清除图像失败: %s\n', ME.message);
            end
        end
        
        function clearAllPlots(obj)
            % 清除所有图像
            try
                % 清除子图
                for i = 1:length(obj.PlotHandles)
                    if ~isempty(obj.PlotHandles{i}) && isvalid(obj.PlotHandles{i})
                        delete(obj.PlotHandles{i});
                    end
                end
                obj.PlotHandles = {};
                
                % 关闭独立窗口
                for i = 1:length(obj.FigureHandles)
                    if ~isempty(obj.FigureHandles{i}) && isvalid(obj.FigureHandles{i})
                        close(obj.FigureHandles{i});
                    end
                end
                obj.FigureHandles = {};
                
            catch ME
                fprintf('清除图像失败: %s\n', ME.message);
            end
        end
        
        function exportPlots(obj, filename, format)
            % 导出图像
            % 输入:
            %   filename - 文件名（不包含扩展名）
            %   format - 格式 ('png', 'jpg', 'pdf', 'eps', 'fig')
            
            if nargin < 3
                format = 'png';
            end
            
            try
                switch obj.CurrentMode
                    case 'subplot'
                        % 导出子图布局
                        if ~isempty(obj.ParentContainer)
                            fig = ancestor(obj.ParentContainer, 'figure');
                            exportgraphics(fig, [filename '.' format]);
                        end
                        
                    case 'independent'
                        % 导出每个独立窗口
                        for i = 1:length(obj.FigureHandles)
                            if isvalid(obj.FigureHandles{i})
                                exportgraphics(obj.FigureHandles{i}, ...
                                    sprintf('%s_%d.%s', filename, i, format));
                            end
                        end
                        
                    otherwise
                        % 其他模式的导出处理
                        fprintf('当前模式不支持导出\n');
                end
                
            catch ME
                fprintf('导出图像失败: %s\n', ME.message);
            end
        end
        
        function setRealTimeMode(obj, enabled)
            % 设置实时更新模式
            obj.IsRealTime = enabled;
            
            if enabled
                % 优化实时显示性能
                for i = 1:length(obj.PlotHandles)
                    if ~isempty(obj.PlotHandles{i})
                        set(obj.PlotHandles{i}, 'NextPlot', 'replacechildren');
                    end
                end
            end
        end
    end
    
    methods (Access = private)
        function initializeDefaultConfigs(obj)
            % 初始化默认配置
            maxPlots = 36; % 6x6 最大布局
            obj.PlotConfigs = cell(maxPlots, 1);
            
            for i = 1:maxPlots
                obj.PlotConfigs{i} = obj.DefaultPlotConfig;
                obj.PlotConfigs{i}.title = sprintf('图像 %d', i);
            end
        end
        
        function createSubplotLayout(obj)
            % 创建子图布局
            rows = obj.CurrentLayout(1);
            cols = obj.CurrentLayout(2);
            
            % 清除现有内容
            if ~isempty(obj.ParentContainer)
                delete(obj.ParentContainer.Children);
            end
            
            obj.PlotHandles = cell(rows * cols, 1);
            
            for i = 1:rows
                for j = 1:cols
                    plotIndex = (i-1) * cols + j;
                    
                    % 创建子图
                    if ~isempty(obj.ParentContainer)
                        ax = uiaxes(obj.ParentContainer);
                        
                        % 计算位置
                        left = (j-1) / cols;
                        bottom = (rows-i) / rows;
                        width = 0.95 / cols;
                        height = 0.95 / rows;
                        
                        ax.Position = [left, bottom, width, height];
                    else
                        % 如果没有父容器，创建在当前图形窗口
                        ax = subplot(rows, cols, plotIndex);
                    end
                    
                    obj.PlotHandles{plotIndex} = ax;
                    
                    % 应用默认配置
                    obj.applyPlotConfig(ax, obj.PlotConfigs{plotIndex});
                end
            end
        end
        
        function createIndependentWindows(obj)
            % 创建独立窗口
            rows = obj.CurrentLayout(1);
            cols = obj.CurrentLayout(2);
            totalPlots = rows * cols;
            
            obj.PlotHandles = cell(totalPlots, 1);
            obj.FigureHandles = cell(totalPlots, 1);
            
            for i = 1:totalPlots
                % 创建新的图形窗口
                fig = figure('Name', sprintf('图像 %d', i), ...
                           'NumberTitle', 'off', ...
                           'Position', [100 + mod(i-1, 4)*250, 100 + floor((i-1)/4)*200, 400, 300]);
                
                ax = axes(fig);
                
                obj.FigureHandles{i} = fig;
                obj.PlotHandles{i} = ax;
                
                % 应用默认配置
                obj.applyPlotConfig(ax, obj.PlotConfigs{i});
            end
        end
        
        function createTabbedLayout(obj)
            % 创建选项卡布局
            rows = obj.CurrentLayout(1);
            cols = obj.CurrentLayout(2);
            totalPlots = rows * cols;
            
            if isempty(obj.ParentContainer)
                error('选项卡模式需要父容器');
            end
            
            % 创建选项卡组
            tabGroup = uitabgroup(obj.ParentContainer);
            
            obj.PlotHandles = cell(totalPlots, 1);
            
            for i = 1:totalPlots
                % 创建选项卡
                tab = uitab(tabGroup, 'Title', sprintf('图像 %d', i));
                
                % 在选项卡中创建坐标轴
                ax = uiaxes(tab);
                ax.Position = [0.1 0.1 0.8 0.8];
                
                obj.PlotHandles{i} = ax;
                
                % 应用默认配置
                obj.applyPlotConfig(ax, obj.PlotConfigs{i});
            end
        end
        
        function createOverlayLayout(obj)
            % 创建叠加布局（所有数据在同一图像中）
            if isempty(obj.ParentContainer)
                error('叠加模式需要父容器');
            end
            
            % 创建单个坐标轴
            ax = uiaxes(obj.ParentContainer);
            ax.Position = [0.1 0.1 0.8 0.8];
            
            obj.PlotHandles = {ax};
            
            % 应用配置
            config = obj.PlotConfigs{1};
            config.title = '叠加显示';
            obj.applyPlotConfig(ax, config);
        end
        
        function applyPlotConfig(obj, ax, config)
            % 应用图像配置到坐标轴
            try
                % 设置标题和标签
                title(ax, config.title, 'FontSize', config.fontSize);
                xlabel(ax, config.xlabel, 'FontSize', config.fontSize);
                ylabel(ax, config.ylabel, 'FontSize', config.fontSize);
                
                % 设置坐标轴范围
                if ~isempty(config.xlim)
                    xlim(ax, config.xlim);
                end
                if ~isempty(config.ylim)
                    ylim(ax, config.ylim);
                end
                
                % 设置网格
                if config.grid
                    grid(ax, 'on');
                else
                    grid(ax, 'off');
                end
                
                % 设置图例
                if ~isempty(config.legend) && ~isempty(config.legend{1})
                    legend(ax, config.legend, 'Location', 'best');
                end
                
                % 设置字体大小
                ax.FontSize = config.fontSize;
                
            catch ME
                fprintf('应用图像配置失败: %s\n', ME.message);
            end
        end
        
        function mergedConfig = mergeConfigs(obj, defaultConfig, userConfig)
            % 合并配置结构体
            mergedConfig = defaultConfig;
            
            if isstruct(userConfig)
                fields = fieldnames(userConfig);
                for i = 1:length(fields)
                    mergedConfig.(fields{i}) = userConfig.(fields{i});
                end
            end
        end
    end
end