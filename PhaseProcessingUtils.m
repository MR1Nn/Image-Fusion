classdef PhaseProcessingUtils < handle
    % PhaseProcessingUtils - 相位数据处理工具类
    % 包含相位解缠、滤波、信号分析等功能
    
    methods (Static)
        
        function unwrappedPhase = advancedPhaseUnwrapping(wrappedPhase, method)
            % 高级相位解缠算法
            % 输入:
            %   wrappedPhase - 包装的相位数据
            %   method - 解缠方法 ('standard', 'quality_guided', 'minimum_norm')
            % 输出:
            %   unwrappedPhase - 解缠后的相位数据
            
            if nargin < 2
                method = 'standard';
            end
            
            switch lower(method)
                case 'standard'
                    unwrappedPhase = unwrap(wrappedPhase);
                    
                case 'quality_guided'
                    % 基于质量图的相位解缠
                    if size(wrappedPhase, 2) > 1
                        % 2D相位解缠
                        unwrappedPhase = PhaseProcessingUtils.qualityGuidedUnwrap2D(wrappedPhase);
                    else
                        % 1D相位解缠，使用梯度质量
                        quality = PhaseProcessingUtils.calculatePhaseQuality1D(wrappedPhase);
                        unwrappedPhase = PhaseProcessingUtils.qualityGuidedUnwrap1D(wrappedPhase, quality);
                    end
                    
                case 'minimum_norm'
                    % 最小范数相位解缠
                    unwrappedPhase = PhaseProcessingUtils.minimumNormUnwrap(wrappedPhase);
                    
                otherwise
                    error('未知的相位解缠方法: %s', method);
            end
        end
        
        function filteredPhase = adaptiveFIRFilter(phaseData, samplingRate, filterParams)
            % 自适应FIR滤波器
            % 输入:
            %   phaseData - 相位数据
            %   samplingRate - 采样率
            %   filterParams - 滤波器参数结构体
            % 输出:
            %   filteredPhase - 滤波后的相位数据
            
            % 默认参数
            if nargin < 3
                filterParams = struct();
            end
            
            % 设置默认值
            if ~isfield(filterParams, 'type'), filterParams.type = 'lowpass'; end
            if ~isfield(filterParams, 'order'), filterParams.order = 50; end
            if ~isfield(filterParams, 'cutoff'), filterParams.cutoff = samplingRate/10; end
            if ~isfield(filterParams, 'window'), filterParams.window = 'hamming'; end
            if ~isfield(filterParams, 'adaptive'), filterParams.adaptive = false; end
            
            % 归一化截止频率
            nyquist = samplingRate / 2;
            normalizedCutoff = filterParams.cutoff / nyquist;
            
            % 确保截止频率在有效范围内
            normalizedCutoff = max(0.01, min(0.99, normalizedCutoff));
            
            if filterParams.adaptive
                % 自适应滤波：根据信号特性调整参数
                [filterParams.order, normalizedCutoff] = PhaseProcessingUtils.adaptiveFilterDesign(phaseData, normalizedCutoff);
            end
            
            % 设计FIR滤波器
            switch lower(filterParams.type)
                case 'lowpass'
                    b = fir1(filterParams.order, normalizedCutoff, 'low', filterParams.window);
                case 'highpass'
                    b = fir1(filterParams.order, normalizedCutoff, 'high', filterParams.window);
                case 'bandpass'
                    if length(normalizedCutoff) ~= 2
                        normalizedCutoff = [normalizedCutoff/2, normalizedCutoff];
                    end
                    b = fir1(filterParams.order, normalizedCutoff, 'bandpass', filterParams.window);
                case 'bandstop'
                    if length(normalizedCutoff) ~= 2
                        normalizedCutoff = [normalizedCutoff/2, normalizedCutoff];
                    end
                    b = fir1(filterParams.order, normalizedCutoff, 'stop', filterParams.window);
                otherwise
                    error('不支持的滤波器类型: %s', filterParams.type);
            end
            
            % 应用滤波器
            filteredPhase = filtfilt(b, 1, phaseData);
        end
        
        function [peaks, peakTimes, peakInterval] = findPhasePeaks(phaseData, timeVector, params)
            % 查找相位峰值及其时间间隔
            % 输入:
            %   phaseData - 相位数据
            %   timeVector - 时间向量
            %   params - 峰值检测参数
            % 输出:
            %   peaks - 峰值
            %   peakTimes - 峰值对应的时间
            %   peakInterval - 峰值间的平均时间间隔
            
            if nargin < 3
                params = struct();
            end
            
            % 默认参数
            if ~isfield(params, 'minPeakHeight'), params.minPeakHeight = []; end
            if ~isfield(params, 'minPeakDistance'), params.minPeakDistance = []; end
            if ~isfield(params, 'minPeakProminence'), params.minPeakProminence = []; end
            
            % 查找峰值
            [peaks, peakLocs] = findpeaks(phaseData, ...
                'MinPeakHeight', params.minPeakHeight, ...
                'MinPeakDistance', params.minPeakDistance, ...
                'MinPeakProminence', params.minPeakProminence);
            
            % 获取峰值时间
            if ~isempty(timeVector) && length(timeVector) == length(phaseData)
                peakTimes = timeVector(peakLocs);
            else
                peakTimes = peakLocs;
            end
            
            % 计算峰值间隔
            if length(peakTimes) > 1
                intervals = diff(peakTimes);
                peakInterval = mean(intervals);
            else
                peakInterval = NaN;
            end
        end
        
        function stats = calculatePhaseStatistics(phaseData)
            % 计算相位数据的统计特性
            % 输入:
            %   phaseData - 相位数据
            % 输出:
            %   stats - 统计信息结构体
            
            stats = struct();
            
            % 基本统计量
            stats.mean = mean(phaseData, 'omitnan');
            stats.std = std(phaseData, 'omitnan');
            stats.var = var(phaseData, 'omitnan');
            stats.min = min(phaseData);
            stats.max = max(phaseData);
            stats.range = stats.max - stats.min;
            
            % 高阶统计量
            stats.skewness = skewness(phaseData);
            stats.kurtosis = kurtosis(phaseData);
            
            % 相位相关统计
            stats.phaseRange = range(phaseData);
            stats.phaseJumps = sum(abs(diff(phaseData)) > pi);
            
            % RMS和峰值因子
            stats.rms = rms(phaseData);
            stats.peakFactor = stats.max / stats.rms;
            
            % 信号能量
            stats.energy = sum(phaseData.^2);
            stats.power = stats.energy / length(phaseData);
        end
        
        function [frequency, magnitude, phase] = phaseFFT(phaseData, samplingRate)
            % 相位数据的FFT分析
            % 输入:
            %   phaseData - 相位数据
            %   samplingRate - 采样率
            % 输出:
            %   frequency - 频率向量
            %   magnitude - 幅度谱
            %   phase - 相位谱
            
            N = length(phaseData);
            
            % 计算FFT
            Y = fft(phaseData);
            
            % 频率向量
            frequency = (0:N-1) * samplingRate / N;
            
            % 只保留正频率部分
            if mod(N, 2) == 0
                frequency = frequency(1:N/2+1);
                Y = Y(1:N/2+1);
            else
                frequency = frequency(1:(N+1)/2);
                Y = Y(1:(N+1)/2);
            end
            
            % 计算幅度和相位
            magnitude = abs(Y);
            phase = angle(Y);
            
            % 归一化
            magnitude = magnitude / N;
            magnitude(2:end-1) = 2 * magnitude(2:end-1); % 除了直流和奈奎斯特频率
        end
        
        function exportData = prepareExportData(rawPhase, unwrappedPhase, filteredPhase, timeVector, metadata)
            % 准备导出数据结构
            % 输入:
            %   rawPhase - 原始相位数据
            %   unwrappedPhase - 解缠相位数据
            %   filteredPhase - 滤波相位数据
            %   timeVector - 时间向量
            %   metadata - 元数据结构体
            % 输出:
            %   exportData - 导出数据结构体
            
            exportData = struct();
            
            % 数据
            exportData.time = timeVector;
            exportData.rawPhase = rawPhase;
            exportData.unwrappedPhase = unwrappedPhase;
            exportData.filteredPhase = filteredPhase;
            
            % 元数据
            if nargin >= 5 && ~isempty(metadata)
                exportData.metadata = metadata;
            else
                exportData.metadata = struct();
            end
            
            % 添加处理时间戳
            exportData.metadata.processedTime = datestr(now);
            
            % 计算统计信息
            if ~isempty(rawPhase)
                exportData.stats.raw = PhaseProcessingUtils.calculatePhaseStatistics(rawPhase);
            end
            if ~isempty(unwrappedPhase)
                exportData.stats.unwrapped = PhaseProcessingUtils.calculatePhaseStatistics(unwrappedPhase);
            end
            if ~isempty(filteredPhase)
                exportData.stats.filtered = PhaseProcessingUtils.calculatePhaseStatistics(filteredPhase);
            end
        end
        
        % 私有辅助方法
        function quality = calculatePhaseQuality1D(phaseData)
            % 计算1D相位质量图
            gradPhase = gradient(phaseData);
            quality = 1 ./ (1 + abs(gradPhase));
        end
        
        function unwrapped = qualityGuidedUnwrap1D(wrapped, quality)
            % 基于质量的1D相位解缠
            [~, sortIdx] = sort(quality, 'descend');
            unwrapped = wrapped;
            
            for i = 2:length(sortIdx)
                idx = sortIdx(i);
                if idx > 1
                    diff_val = unwrapped(idx) - unwrapped(idx-1);
                    unwrapped(idx) = unwrapped(idx) - 2*pi*round(diff_val/(2*pi));
                end
                if idx < length(unwrapped)
                    diff_val = unwrapped(idx+1) - unwrapped(idx);
                    unwrapped(idx+1) = unwrapped(idx+1) - 2*pi*round(diff_val/(2*pi));
                end
            end
        end
        
        function unwrapped = qualityGuidedUnwrap2D(wrapped)
            % 2D质量引导相位解缠（简化版本）
            unwrapped = unwrap(unwrap(wrapped, [], 1), [], 2);
        end
        
        function unwrapped = minimumNormUnwrap(wrapped)
            % 最小范数相位解缠
            % 这是一个简化的实现
            N = length(wrapped);
            A = eye(N) - diag(ones(N-1,1), 1);
            A = A(1:end-1, :);
            
            b = diff(wrapped);
            b = b - 2*pi*round(b/(2*pi));
            
            % 最小二乘求解
            phi = A \ b;
            unwrapped = cumsum([wrapped(1); phi]);
        end
        
        function [optimalOrder, optimalCutoff] = adaptiveFilterDesign(signal, initialCutoff)
            % 自适应滤波器设计
            % 基于信号特性自动调整滤波器参数
            
            % 计算信号的功率谱密度
            [pxx, f] = periodogram(signal);
            
            % 寻找主要频率成分
            [~, maxIdx] = max(pxx);
            dominantFreq = f(maxIdx);
            
            % 根据主要频率调整截止频率
            if dominantFreq < initialCutoff
                optimalCutoff = dominantFreq * 1.5;
            else
                optimalCutoff = initialCutoff;
            end
            
            % 根据信号长度和噪声水平调整滤波器阶数
            signalLength = length(signal);
            noiseLevel = std(diff(signal));
            
            if noiseLevel > 0.5
                optimalOrder = min(100, round(signalLength/10));
            else
                optimalOrder = min(50, round(signalLength/20));
            end
        end
    end
end