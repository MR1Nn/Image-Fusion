classdef ConfigManager < handle
    % ConfigManager - 配置管理器
    % 负责管理应用程序的各种配置参数，包括保存、加载和验证
    
    properties (Access = private)
        ConfigFile = 'radar_config.mat'  % 配置文件名
        ConfigData = struct()            % 配置数据
        IsModified = false               % 配置是否被修改
    end
    
    properties (Access = public, Constant)
        % 默认配置
        DEFAULT_CONFIG = struct(...
            'Connection', struct(...
                'COMPort', 'COM1', ...
                'BaudRate', 115200, ...
                'Timeout', 1, ...
                'ByteOrder', 'little-endian', ...
                'AutoReconnect', false ...
            ), ...
            'DataProcessing', struct(...
                'SamplingRate', 1000, ...
                'BufferSize', 10000, ...
                'EnableUnwrapping', true, ...
                'EnableFiltering', true, ...
                'RealTimeProcessing', false, ...
                'UnwrapMethod', 'standard' ...
            ), ...
            'Filter', struct(...
                'Type', 'lowpass', ...
                'Order', 50, ...
                'CutoffFreq', 50, ...
                'Window', 'hamming', ...
                'Adaptive', false ...
            ), ...
            'Display', struct(...
                'PlotMode', 'subplot', ...
                'PlotRows', 2, ...
                'PlotCols', 2, ...
                'ColorScheme', 'default', ...
                'FontSize', 10, ...
                'LineWidth', 1.5, ...
                'MarkerSize', 6, ...
                'GridEnabled', true, ...
                'LegendEnabled', true, ...
                'AutoScale', true, ...
                'RefreshRate', 10 ...
            ), ...
            'Export', struct(...
                'DefaultFormat', 'csv', ...
                'IncludeTimestamp', true, ...
                'IncludeMetadata', true, ...
                'Precision', 6, ...
                'AutoSave', false, ...
                'AutoSaveInterval', 300 ...
            ), ...
            'Advanced', struct(...
                'DebugMode', false, ...
                'LogLevel', 'info', ...
                'MaxLogSize', 10, ...
                'PerformanceMonitoring', false, ...
                'CustomCommands', {{}} ...
            ) ...
        );
        
        % 配置验证规则
        VALIDATION_RULES = struct(...
            'Connection', struct(...
                'COMPort', @(x) ischar(x) && startsWith(x, 'COM'), ...
                'BaudRate', @(x) isnumeric(x) && ismember(x, [9600, 19200, 38400, 57600, 115200, 230400, 460800, 921600]), ...
                'Timeout', @(x) isnumeric(x) && x > 0 && x <= 60 ...
            ), ...
            'DataProcessing', struct(...
                'SamplingRate', @(x) isnumeric(x) && x > 0 && x <= 100000, ...
                'BufferSize', @(x) isnumeric(x) && x >= 100 && x <= 100000 ...
            ), ...
            'Filter', struct(...
                'Order', @(x) isnumeric(x) && x >= 1 && x <= 1000, ...
                'CutoffFreq', @(x) isnumeric(x) && x > 0 ...
            ), ...
            'Display', struct(...
                'PlotRows', @(x) isnumeric(x) && x >= 1 && x <= 6, ...
                'PlotCols', @(x) isnumeric(x) && x >= 1 && x <= 6, ...
                'FontSize', @(x) isnumeric(x) && x >= 6 && x <= 20, ...
                'LineWidth', @(x) isnumeric(x) && x > 0 && x <= 10, ...
                'RefreshRate', @(x) isnumeric(x) && x >= 1 && x <= 100 ...
            ) ...
        );
    end
    
    events
        ConfigChanged           % 配置改变事件
        ConfigSaved            % 配置保存事件
        ConfigLoaded           % 配置加载事件
    end
    
    methods
        function obj = ConfigManager(configFile)
            % 构造函数
            if nargin >= 1
                obj.ConfigFile = configFile;
            end
            
            % 初始化配置
            obj.ConfigData = obj.DEFAULT_CONFIG;
            
            % 尝试加载现有配置
            obj.loadConfig();
        end
        
        function success = loadConfig(obj, filename)
            % 加载配置文件
            success = false;
            
            if nargin >= 2
                obj.ConfigFile = filename;
            end
            
            try
                if exist(obj.ConfigFile, 'file')
                    loadedData = load(obj.ConfigFile);
                    
                    if isfield(loadedData, 'config')
                        % 合并加载的配置与默认配置
                        obj.ConfigData = obj.mergeConfigs(obj.DEFAULT_CONFIG, loadedData.config);
                        
                        % 验证配置
                        obj.validateConfig();
                        
                        obj.IsModified = false;
                        success = true;
                        
                        fprintf('配置文件加载成功: %s\n', obj.ConfigFile);
                        
                        % 触发配置加载事件
                        notify(obj, 'ConfigLoaded');
                    else
                        fprintf('配置文件格式错误\n');
                    end
                else
                    fprintf('配置文件不存在，使用默认配置\n');
                    success = true; % 使用默认配置也算成功
                end
                
            catch ME
                fprintf('加载配置文件失败: %s\n', ME.message);
                % 使用默认配置
                obj.ConfigData = obj.DEFAULT_CONFIG;
            end
        end
        
        function success = saveConfig(obj, filename)
            % 保存配置文件
            success = false;
            
            if nargin >= 2
                obj.ConfigFile = filename;
            end
            
            try
                % 验证配置
                obj.validateConfig();
                
                % 保存配置
                config = obj.ConfigData; %#ok<NASGU>
                save(obj.ConfigFile, 'config');
                
                obj.IsModified = false;
                success = true;
                
                fprintf('配置文件保存成功: %s\n', obj.ConfigFile);
                
                % 触发配置保存事件
                notify(obj, 'ConfigSaved');
                
            catch ME
                fprintf('保存配置文件失败: %s\n', ME.message);
            end
        end
        
        function value = get(obj, category, parameter)
            % 获取配置参数
            % 输入:
            %   category - 配置类别
            %   parameter - 参数名称（可选）
            % 输出:
            %   value - 参数值
            
            try
                if nargin == 2
                    % 返回整个类别
                    if isfield(obj.ConfigData, category)
                        value = obj.ConfigData.(category);
                    else
                        value = [];
                        fprintf('配置类别不存在: %s\n', category);
                    end
                else
                    % 返回特定参数
                    if isfield(obj.ConfigData, category) && isfield(obj.ConfigData.(category), parameter)
                        value = obj.ConfigData.(category).(parameter);
                    else
                        value = [];
                        fprintf('配置参数不存在: %s.%s\n', category, parameter);
                    end
                end
                
            catch ME
                fprintf('获取配置参数失败: %s\n', ME.message);
                value = [];
            end
        end
        
        function success = set(obj, category, parameter, value)
            % 设置配置参数
            % 输入:
            %   category - 配置类别
            %   parameter - 参数名称或结构体（如果是结构体，则value参数忽略）
            %   value - 参数值
            
            success = false;
            
            try
                if isstruct(parameter)
                    % 设置整个类别
                    obj.ConfigData.(category) = parameter;
                else
                    % 设置特定参数
                    if ~isfield(obj.ConfigData, category)
                        obj.ConfigData.(category) = struct();
                    end
                    obj.ConfigData.(category).(parameter) = value;
                end
                
                % 验证设置的参数
                if obj.validateParameter(category, parameter, value)
                    obj.IsModified = true;
                    success = true;
                    
                    % 触发配置改变事件
                    notify(obj, 'ConfigChanged');
                else
                    fprintf('参数验证失败: %s.%s\n', category, parameter);
                end
                
            catch ME
                fprintf('设置配置参数失败: %s\n', ME.message);
            end
        end
        
        function resetToDefault(obj, category)
            % 重置配置为默认值
            % 输入:
            %   category - 要重置的类别（可选，如果不提供则重置全部）
            
            try
                if nargin >= 2
                    % 重置特定类别
                    if isfield(obj.DEFAULT_CONFIG, category)
                        obj.ConfigData.(category) = obj.DEFAULT_CONFIG.(category);
                        fprintf('已重置配置类别: %s\n', category);
                    else
                        fprintf('配置类别不存在: %s\n', category);
                        return;
                    end
                else
                    % 重置全部配置
                    obj.ConfigData = obj.DEFAULT_CONFIG;
                    fprintf('已重置所有配置为默认值\n');
                end
                
                obj.IsModified = true;
                
                % 触发配置改变事件
                notify(obj, 'ConfigChanged');
                
            catch ME
                fprintf('重置配置失败: %s\n', ME.message);
            end
        end
        
        function configStruct = exportConfig(obj)
            % 导出配置结构体
            configStruct = obj.ConfigData;
        end
        
        function success = importConfig(obj, configStruct)
            % 导入配置结构体
            success = false;
            
            try
                if isstruct(configStruct)
                    % 合并导入的配置
                    obj.ConfigData = obj.mergeConfigs(obj.ConfigData, configStruct);
                    
                    % 验证配置
                    obj.validateConfig();
                    
                    obj.IsModified = true;
                    success = true;
                    
                    fprintf('配置导入成功\n');
                    
                    % 触发配置改变事件
                    notify(obj, 'ConfigChanged');
                else
                    fprintf('导入的配置格式错误\n');
                end
                
            catch ME
                fprintf('导入配置失败: %s\n', ME.message);
            end
        end
        
        function success = exportToFile(obj, filename, format)
            % 导出配置到文件
            % 输入:
            %   filename - 文件名
            %   format - 格式 ('mat', 'json', 'xml')
            
            success = false;
            
            if nargin < 3
                format = 'mat';
            end
            
            try
                switch lower(format)
                    case 'mat'
                        config = obj.ConfigData; %#ok<NASGU>
                        save(filename, 'config');
                        
                    case 'json'
                        jsonStr = jsonencode(obj.ConfigData);
                        fid = fopen(filename, 'w');
                        fprintf(fid, '%s', jsonStr);
                        fclose(fid);
                        
                    case 'xml'
                        % 简单的XML导出（需要更复杂的实现）
                        obj.writeXML(filename, obj.ConfigData);
                        
                    otherwise
                        error('不支持的格式: %s', format);
                end
                
                success = true;
                fprintf('配置导出成功: %s\n', filename);
                
            catch ME
                fprintf('导出配置失败: %s\n', ME.message);
            end
        end
        
        function isModified = hasUnsavedChanges(obj)
            % 检查是否有未保存的更改
            isModified = obj.IsModified;
        end
        
        function categories = getCategories(obj)
            % 获取所有配置类别
            categories = fieldnames(obj.ConfigData);
        end
        
        function parameters = getParameters(obj, category)
            % 获取指定类别的所有参数
            parameters = {};
            
            if isfield(obj.ConfigData, category)
                parameters = fieldnames(obj.ConfigData.(category));
            end
        end
        
        function info = getParameterInfo(obj, category, parameter)
            % 获取参数信息（类型、默认值、验证规则等）
            info = struct();
            
            try
                % 默认值
                if isfield(obj.DEFAULT_CONFIG, category) && ...
                   isfield(obj.DEFAULT_CONFIG.(category), parameter)
                    info.defaultValue = obj.DEFAULT_CONFIG.(category).(parameter);
                    info.currentValue = obj.get(category, parameter);
                    info.type = class(info.defaultValue);
                end
                
                % 验证规则
                if isfield(obj.VALIDATION_RULES, category) && ...
                   isfield(obj.VALIDATION_RULES.(category), parameter)
                    info.validationRule = obj.VALIDATION_RULES.(category).(parameter);
                end
                
                % 描述信息
                info.description = obj.getParameterDescription(category, parameter);
                
            catch ME
                fprintf('获取参数信息失败: %s\n', ME.message);
            end
        end
    end
    
    methods (Access = private)
        function validateConfig(obj)
            % 验证整个配置
            categories = fieldnames(obj.ConfigData);
            
            for i = 1:length(categories)
                category = categories{i};
                
                if isfield(obj.VALIDATION_RULES, category)
                    parameters = fieldnames(obj.ConfigData.(category));
                    
                    for j = 1:length(parameters)
                        parameter = parameters{j};
                        value = obj.ConfigData.(category).(parameter);
                        
                        if ~obj.validateParameter(category, parameter, value)
                            fprintf('警告: 参数验证失败 %s.%s\n', category, parameter);
                            % 使用默认值
                            if isfield(obj.DEFAULT_CONFIG, category) && ...
                               isfield(obj.DEFAULT_CONFIG.(category), parameter)
                                obj.ConfigData.(category).(parameter) = ...
                                    obj.DEFAULT_CONFIG.(category).(parameter);
                            end
                        end
                    end
                end
            end
        end
        
        function isValid = validateParameter(obj, category, parameter, value)
            % 验证单个参数
            isValid = true;
            
            try
                if isfield(obj.VALIDATION_RULES, category) && ...
                   isfield(obj.VALIDATION_RULES.(category), parameter)
                    
                    validationFunc = obj.VALIDATION_RULES.(category).(parameter);
                    if isa(validationFunc, 'function_handle')
                        isValid = validationFunc(value);
                    end
                end
                
            catch ME
                fprintf('参数验证错误: %s\n', ME.message);
                isValid = false;
            end
        end
        
        function merged = mergeConfigs(obj, config1, config2)
            % 合并两个配置结构体
            merged = config1;
            
            if isstruct(config2)
                fields = fieldnames(config2);
                
                for i = 1:length(fields)
                    field = fields{i};
                    
                    if isfield(merged, field) && isstruct(merged.(field)) && isstruct(config2.(field))
                        % 递归合并子结构
                        merged.(field) = obj.mergeConfigs(merged.(field), config2.(field));
                    else
                        % 直接覆盖
                        merged.(field) = config2.(field);
                    end
                end
            end
        end
        
        function description = getParameterDescription(obj, category, parameter)
            % 获取参数描述（可以扩展为从文件或数据库读取）
            descriptions = struct(...
                'Connection', struct(...
                    'COMPort', 'Serial communication port', ...
                    'BaudRate', 'Communication baud rate', ...
                    'Timeout', 'Communication timeout in seconds' ...
                ), ...
                'DataProcessing', struct(...
                    'SamplingRate', 'Data sampling rate in Hz', ...
                    'BufferSize', 'Data buffer size', ...
                    'EnableUnwrapping', 'Enable phase unwrapping' ...
                ), ...
                'Filter', struct(...
                    'Type', 'Filter type (lowpass, highpass, bandpass, bandstop)', ...
                    'Order', 'Filter order', ...
                    'CutoffFreq', 'Cutoff frequency in Hz' ...
                ), ...
                'Display', struct(...
                    'PlotRows', 'Number of subplot rows', ...
                    'PlotCols', 'Number of subplot columns', ...
                    'FontSize', 'Font size for plots' ...
                ) ...
            );
            
            if isfield(descriptions, category) && isfield(descriptions.(category), parameter)
                description = descriptions.(category).(parameter);
            else
                description = 'No description available';
            end
        end
        
        function writeXML(obj, filename, data, rootName)
            % 简单的XML写入函数
            if nargin < 4
                rootName = 'config';
            end
            
            fid = fopen(filename, 'w');
            fprintf(fid, '<?xml version="1.0" encoding="UTF-8"?>\n');
            fprintf(fid, '<%s>\n', rootName);
            
            obj.writeXMLStruct(fid, data, 1);
            
            fprintf(fid, '</%s>\n', rootName);
            fclose(fid);
        end
        
        function writeXMLStruct(obj, fid, data, level)
            % 递归写入XML结构
            indent = repmat('  ', 1, level);
            
            if isstruct(data)
                fields = fieldnames(data);
                for i = 1:length(fields)
                    field = fields{i};
                    value = data.(field);
                    
                    fprintf(fid, '%s<%s>', indent, field);
                    
                    if isstruct(value)
                        fprintf(fid, '\n');
                        obj.writeXMLStruct(fid, value, level + 1);
                        fprintf(fid, '%s</%s>\n', indent, field);
                    else
                        fprintf(fid, '%s</%s>\n', obj.valueToString(value), field);
                    end
                end
            end
        end
        
        function str = valueToString(obj, value)
            % 将值转换为字符串
            if ischar(value)
                str = value;
            elseif isnumeric(value)
                if isscalar(value)
                    str = num2str(value);
                else
                    str = mat2str(value);
                end
            elseif islogical(value)
                if value
                    str = 'true';
                else
                    str = 'false';
                end
            else
                str = 'unsupported_type';
            end
        end
    end
end