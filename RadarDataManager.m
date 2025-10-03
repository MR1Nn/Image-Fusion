classdef RadarDataManager < handle
    % RadarDataManager - 雷达数据管理类
    % 负责与下位机通信、数据接收、解析和缓存
    
    properties (Access = private)
        SerialPort              % 串口对象
        IsConnected = false     % 连接状态
        DataBuffer              % 数据缓冲区
        BufferSize = 10000      % 缓冲区大小
        PacketSize = 256        % 数据包大小
        SyncWord = [0xAA, 0x55] % 同步字
        DataCallback            % 数据回调函数
        ErrorCallback           % 错误回调函数
    end
    
    properties (Access = public)
        COMPort = 'COM1'        % COM端口
        BaudRate = 115200       % 波特率
        Timeout = 1             % 超时时间(秒)
        ByteOrder = 'little-endian' % 字节序
        
        % 数据统计
        TotalFramesReceived = 0 % 总接收帧数
        TotalBytesReceived = 0  % 总接收字节数
        ErrorFrames = 0         % 错误帧数
        LastFrameTime           % 最后一帧时间
        DataRate = 0            % 数据速率(Hz)
        
        % 数据格式配置
        DataFormat = struct(...
            'frameHeader', [0xAA, 0x55, 0x01, 0x02], ...
            'frameSize', 256, ...
            'phaseDataOffset', 8, ...
            'phaseDataLength', 240, ...
            'checksumOffset', 252, ...
            'frameFooter', [0x0D, 0x0A] ...
        );
    end
    
    events
        DataReceived            % 数据接收事件
        ConnectionChanged       % 连接状态改变事件
        ErrorOccurred          % 错误发生事件
    end
    
    methods
        function obj = RadarDataManager(comPort, baudRate)
            % 构造函数
            if nargin >= 1
                obj.COMPort = comPort;
            end
            if nargin >= 2
                obj.BaudRate = baudRate;
            end
            
            % 初始化数据缓冲区
            obj.DataBuffer = CircularBuffer(obj.BufferSize);
            obj.LastFrameTime = tic;
        end
        
        function success = connect(obj)
            % 连接到设备
            success = false;
            
            try
                % 如果已连接，先断开
                if obj.IsConnected
                    obj.disconnect();
                end
                
                % 创建串口对象
                obj.SerialPort = serialport(obj.COMPort, obj.BaudRate);
                
                % 配置串口参数
                obj.SerialPort.Timeout = obj.Timeout;
                obj.SerialPort.ByteOrder = obj.ByteOrder;
                
                % 配置数据接收回调
                configureCallback(obj.SerialPort, "byte", obj.PacketSize, @obj.dataReceivedCallback);
                
                obj.IsConnected = true;
                success = true;
                
                % 触发连接状态改变事件
                notify(obj, 'ConnectionChanged');
                
                fprintf('成功连接到 %s，波特率: %d\n', obj.COMPort, obj.BaudRate);
                
            catch ME
                obj.IsConnected = false;
                if ~isempty(obj.ErrorCallback)
                    obj.ErrorCallback(['连接失败: ' ME.message]);
                end
                notify(obj, 'ErrorOccurred', ErrorEventData(['连接失败: ' ME.message]));
                fprintf('连接失败: %s\n', ME.message);
            end
        end
        
        function disconnect(obj)
            % 断开连接
            try
                if ~isempty(obj.SerialPort) && isvalid(obj.SerialPort)
                    % 清除回调函数
                    configureCallback(obj.SerialPort, "off");
                    
                    % 删除串口对象
                    delete(obj.SerialPort);
                    obj.SerialPort = [];
                end
                
                obj.IsConnected = false;
                
                % 触发连接状态改变事件
                notify(obj, 'ConnectionChanged');
                
                fprintf('已断开连接\n');
                
            catch ME
                if ~isempty(obj.ErrorCallback)
                    obj.ErrorCallback(['断开连接失败: ' ME.message]);
                end
                fprintf('断开连接失败: %s\n', ME.message);
            end
        end
        
        function success = sendCommand(obj, command)
            % 发送命令到设备
            success = false;
            
            if ~obj.IsConnected
                fprintf('设备未连接\n');
                return;
            end
            
            try
                write(obj.SerialPort, command, "uint8");
                success = true;
                fprintf('命令发送成功\n');
                
            catch ME
                if ~isempty(obj.ErrorCallback)
                    obj.ErrorCallback(['发送命令失败: ' ME.message]);
                end
                fprintf('发送命令失败: %s\n', ME.message);
            end
        end
        
        function [phaseData, timestamp] = getLatestPhaseData(obj)
            % 获取最新的相位数据
            phaseData = [];
            timestamp = [];
            
            if obj.DataBuffer.Count > 0
                latestFrame = obj.DataBuffer.getLatest();
                if ~isempty(latestFrame)
                    phaseData = latestFrame.phaseData;
                    timestamp = latestFrame.timestamp;
                end
            end
        end
        
        function [phaseDataArray, timestamps] = getPhaseDataHistory(obj, numFrames)
            % 获取历史相位数据
            if nargin < 2
                numFrames = obj.DataBuffer.Count;
            end
            
            frames = obj.DataBuffer.getLast(numFrames);
            
            if ~isempty(frames)
                phaseDataArray = cell2mat({frames.phaseData}');
                timestamps = [frames.timestamp]';
            else
                phaseDataArray = [];
                timestamps = [];
            end
        end
        
        function clearBuffer(obj)
            % 清空数据缓冲区
            obj.DataBuffer.clear();
            obj.TotalFramesReceived = 0;
            obj.TotalBytesReceived = 0;
            obj.ErrorFrames = 0;
        end
        
        function setDataCallback(obj, callback)
            % 设置数据回调函数
            obj.DataCallback = callback;
        end
        
        function setErrorCallback(obj, callback)
            % 设置错误回调函数
            obj.ErrorCallback = callback;
        end
        
        function stats = getStatistics(obj)
            % 获取统计信息
            stats = struct();
            stats.totalFramesReceived = obj.TotalFramesReceived;
            stats.totalBytesReceived = obj.TotalBytesReceived;
            stats.errorFrames = obj.ErrorFrames;
            stats.errorRate = obj.ErrorFrames / max(1, obj.TotalFramesReceived);
            stats.dataRate = obj.DataRate;
            stats.bufferUsage = obj.DataBuffer.Count / obj.BufferSize;
            stats.isConnected = obj.IsConnected;
        end
        
        function success = startContinuousAcquisition(obj)
            % 开始连续数据采集
            success = false;
            
            if ~obj.IsConnected
                fprintf('设备未连接\n');
                return;
            end
            
            % 发送开始采集命令
            startCommand = [0xAA, 0x55, 0x10, 0x01, 0x00, 0x00, 0x00, 0x00];
            success = obj.sendCommand(startCommand);
            
            if success
                fprintf('开始连续数据采集\n');
            end
        end
        
        function success = stopContinuousAcquisition(obj)
            % 停止连续数据采集
            success = false;
            
            if ~obj.IsConnected
                fprintf('设备未连接\n');
                return;
            end
            
            % 发送停止采集命令
            stopCommand = [0xAA, 0x55, 0x10, 0x00, 0x00, 0x00, 0x00, 0x00];
            success = obj.sendCommand(stopCommand);
            
            if success
                fprintf('停止连续数据采集\n');
            end
        end
    end
    
    methods (Access = private)
        function dataReceivedCallback(obj, src, ~)
            % 数据接收回调函数
            try
                % 读取可用数据
                data = read(src, src.NumBytesAvailable, "uint8");
                
                if isempty(data)
                    return;
                end
                
                % 解析数据帧
                frames = obj.parseDataFrames(data);
                
                % 处理每一帧
                for i = 1:length(frames)
                    frame = frames(i);
                    
                    % 验证帧的完整性
                    if obj.validateFrame(frame)
                        % 存储到缓冲区
                        obj.DataBuffer.add(frame);
                        
                        % 更新统计信息
                        obj.TotalFramesReceived = obj.TotalFramesReceived + 1;
                        obj.TotalBytesReceived = obj.TotalBytesReceived + length(frame.rawData);
                        
                        % 计算数据速率
                        currentTime = toc(obj.LastFrameTime);
                        if currentTime > 0
                            obj.DataRate = 1 / currentTime;
                        end
                        obj.LastFrameTime = tic;
                        
                        % 触发数据接收事件
                        notify(obj, 'DataReceived', DataEventData(frame));
                        
                        % 调用数据回调函数
                        if ~isempty(obj.DataCallback)
                            obj.DataCallback(frame);
                        end
                    else
                        obj.ErrorFrames = obj.ErrorFrames + 1;
                        fprintf('接收到无效数据帧\n');
                    end
                end
                
            catch ME
                if ~isempty(obj.ErrorCallback)
                    obj.ErrorCallback(['数据接收错误: ' ME.message]);
                end
                notify(obj, 'ErrorOccurred', ErrorEventData(['数据接收错误: ' ME.message]));
                fprintf('数据接收错误: %s\n', ME.message);
            end
        end
        
        function frames = parseDataFrames(obj, rawData)
            % 解析原始数据为数据帧
            frames = [];
            
            % 查找帧头
            headerPattern = obj.DataFormat.frameHeader;
            headerIndices = strfind(rawData, headerPattern);
            
            for i = 1:length(headerIndices)
                startIdx = headerIndices(i);
                endIdx = startIdx + obj.DataFormat.frameSize - 1;
                
                % 检查是否有完整的帧
                if endIdx <= length(rawData)
                    frameData = rawData(startIdx:endIdx);
                    
                    % 创建帧结构
                    frame = struct();
                    frame.rawData = frameData;
                    frame.timestamp = now;
                    
                    % 提取相位数据
                    phaseStart = obj.DataFormat.phaseDataOffset + 1;
                    phaseEnd = phaseStart + obj.DataFormat.phaseDataLength - 1;
                    
                    if phaseEnd <= length(frameData)
                        % 将字节数据转换为相位数据（假设为16位整数）
                        phaseBytes = frameData(phaseStart:phaseEnd);
                        
                        % 重组为16位整数
                        if mod(length(phaseBytes), 2) == 0
                            phaseInts = typecast(uint8(phaseBytes), 'int16');
                            
                            % 转换为弧度
                            frame.phaseData = double(phaseInts) * pi / 32768;
                        else
                            % 如果字节数为奇数，跳过最后一个字节
                            phaseBytes = phaseBytes(1:end-1);
                            phaseInts = typecast(uint8(phaseBytes), 'int16');
                            frame.phaseData = double(phaseInts) * pi / 32768;
                        end
                    else
                        frame.phaseData = [];
                    end
                    
                    % 提取其他信息（如需要）
                    frame.frameNumber = obj.TotalFramesReceived + 1;
                    
                    frames = [frames, frame];
                end
            end
        end
        
        function isValid = validateFrame(obj, frame)
            % 验证数据帧的有效性
            isValid = false;
            
            if isempty(frame) || isempty(frame.rawData)
                return;
            end
            
            % 检查帧大小
            if length(frame.rawData) ~= obj.DataFormat.frameSize
                return;
            end
            
            % 检查帧头
            header = frame.rawData(1:length(obj.DataFormat.frameHeader));
            if ~isequal(header, obj.DataFormat.frameHeader)
                return;
            end
            
            % 检查帧尾（如果有）
            if ~isempty(obj.DataFormat.frameFooter)
                footerStart = length(frame.rawData) - length(obj.DataFormat.frameFooter) + 1;
                footer = frame.rawData(footerStart:end);
                if ~isequal(footer, obj.DataFormat.frameFooter)
                    return;
                end
            end
            
            % 检查校验和（如果有）
            if obj.DataFormat.checksumOffset > 0
                % 简单的校验和验证
                checksumIdx = obj.DataFormat.checksumOffset + 1;
                if checksumIdx <= length(frame.rawData)
                    expectedChecksum = frame.rawData(checksumIdx);
                    dataForChecksum = frame.rawData(1:checksumIdx-1);
                    calculatedChecksum = mod(sum(dataForChecksum), 256);
                    
                    if expectedChecksum ~= calculatedChecksum
                        return;
                    end
                end
            end
            
            isValid = true;
        end
    end
end

% 辅助类：循环缓冲区
classdef CircularBuffer < handle
    properties (Access = private)
        Buffer
        Head = 1
        Tail = 1
        Count = 0
        MaxSize
    end
    
    methods
        function obj = CircularBuffer(maxSize)
            obj.MaxSize = maxSize;
            obj.Buffer = cell(maxSize, 1);
        end
        
        function add(obj, data)
            obj.Buffer{obj.Tail} = data;
            obj.Tail = mod(obj.Tail, obj.MaxSize) + 1;
            
            if obj.Count < obj.MaxSize
                obj.Count = obj.Count + 1;
            else
                obj.Head = mod(obj.Head, obj.MaxSize) + 1;
            end
        end
        
        function data = getLatest(obj)
            if obj.Count == 0
                data = [];
                return;
            end
            
            latestIdx = mod(obj.Tail - 2 + obj.MaxSize, obj.MaxSize) + 1;
            data = obj.Buffer{latestIdx};
        end
        
        function dataArray = getLast(obj, n)
            if obj.Count == 0 || n <= 0
                dataArray = [];
                return;
            end
            
            n = min(n, obj.Count);
            dataArray = cell(n, 1);
            
            for i = 1:n
                idx = mod(obj.Tail - i - 1 + obj.MaxSize, obj.MaxSize) + 1;
                dataArray{n - i + 1} = obj.Buffer{idx};
            end
            
            dataArray = [dataArray{:}];
        end
        
        function clear(obj)
            obj.Head = 1;
            obj.Tail = 1;
            obj.Count = 0;
        end
    end
end

% 事件数据类
classdef DataEventData < event.EventData
    properties
        Frame
    end
    
    methods
        function obj = DataEventData(frame)
            obj.Frame = frame;
        end
    end
end

classdef ErrorEventData < event.EventData
    properties
        Message
    end
    
    methods
        function obj = ErrorEventData(message)
            obj.Message = message;
        end
    end
end