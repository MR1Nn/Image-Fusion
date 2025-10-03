function config = radar_app_config()
    % 毫米波雷达上位机配置文件
    % 修改此文件中的参数来配置应用
    
    config = struct();
    
    %% 串口配置
    config.serial = struct();
    config.serial.port = 'COM3';           % Windows: 'COM3', Linux: '/dev/ttyUSB0', macOS: '/dev/tty.usbserial-XXXX'
    config.serial.baudrate = 115200;      % 波特率
    config.serial.databits = 8;            % 数据位
    config.serial.stopbits = 1;            % 停止位
    config.serial.parity = 'none';         % 校验位: 'none', 'even', 'odd'
    config.serial.terminator = 'LF';       % 终止符: 'LF', 'CR', 'CR/LF'
    
    %% 数据采集配置
    config.data = struct();
    config.data.sampling_rate = 1000;      % 采样率 (Hz)
    config.data.buffer_size = 10000;       % 缓冲区大小
    config.data.auto_save_interval = 60;   % 自动保存间隔 (秒)
    config.data.max_file_size = 100;       % 最大文件大小 (MB)
    
    %% 信号处理配置
    config.signal_processing = struct();
    config.signal_processing.fir_filter_length = 64;        % FIR滤波器长度
    config.signal_processing.fir_cutoff_freq = 50;          % FIR滤波器截止频率 (Hz)
    config.signal_processing.fir_filter_type = 'low';      % FIR滤波器类型: 'low', 'high', 'band'
    config.signal_processing.peak_min_height = 0.1;        % 峰值检测最小高度
    config.signal_processing.peak_min_distance = 50;        % 峰值检测最小距离 (样本数)
    config.signal_processing.unwrap_threshold = pi;         % 相位解缠阈值
    
    %% 显示配置
    config.display = struct();
    config.display.default_rows = 2;                       % 默认行数
    config.display.default_cols = 2;                        % 默认列数
    config.display.max_rows = 10;                          % 最大行数
    config.display.max_cols = 10;                          % 最大列数
    config.display.line_width = 1.5;                       % 线条宽度
    config.display.grid_enabled = true;                    % 是否显示网格
    config.display.auto_scale = true;                      % 自动缩放
    config.display.refresh_rate = 10;                     % 刷新率 (Hz)
    
    %% 文件配置
    config.files = struct();
    config.files.data_directory = 'data';                  % 数据目录
    config.files.export_directory = 'exports';            % 导出目录
    config.files.backup_directory = 'backups';            % 备份目录
    config.files.supported_formats = {'.mat', '.csv', '.txt'}; % 支持的文件格式
    config.files.auto_backup = true;                      % 自动备份
    config.files.backup_interval = 300;                   % 备份间隔 (秒)
    
    %% 界面配置
    config.ui = struct();
    config.ui.window_width = 1200;                        % 窗口宽度
    config.ui.window_height = 800;                        % 窗口高度
    config.ui.font_size = 10;                             % 字体大小
    config.ui.theme = 'light';                            % 主题: 'light', 'dark'
    config.ui.language = 'chinese';                       % 语言: 'chinese', 'english'
    config.ui.show_tooltips = true;                       % 显示工具提示
    config.ui.confirm_exit = true;                        % 退出时确认
    
    %% 高级配置
    config.advanced = struct();
    config.advanced.debug_mode = false;                   % 调试模式
    config.advanced.log_level = 'info';                   % 日志级别: 'debug', 'info', 'warning', 'error'
    config.advanced.performance_monitoring = false;       % 性能监控
    config.advanced.memory_limit = 1024;                 % 内存限制 (MB)
    config.advanced.max_plot_points = 10000;             % 最大绘图点数
    
    %% 算法参数
    config.algorithms = struct();
    config.algorithms.breathing_freq_range = [0.1, 0.5];  % 呼吸频率范围 (Hz)
    config.algorithms.heartbeat_freq_range = [0.8, 2.0]; % 心跳频率范围 (Hz)
    config.algorithms.noise_threshold = 0.05;             % 噪声阈值
    config.algorithms.smoothing_window = 5;               % 平滑窗口大小
    config.algorithms.detection_sensitivity = 0.8;        % 检测灵敏度
    
    %% 导出配置
    config.export = struct();
    config.export.csv_delimiter = ',';                    % CSV分隔符
    config.export.csv_decimal_separator = '.';           % 小数点分隔符
    config.export.image_format = 'png';                  % 图像格式: 'png', 'jpg', 'fig'
    config.export.image_dpi = 300;                       % 图像DPI
    config.export.image_quality = 95;                    % 图像质量 (1-100)
    
    %% 网络配置 (如果支持网络数据源)
    config.network = struct();
    config.network.enabled = false;                       % 启用网络功能
    config.network.host = 'localhost';                    % 主机地址
    config.network.port = 8080;                           % 端口
    config.network.timeout = 30;                          % 超时时间 (秒)
    config.network.retry_count = 3;                       % 重试次数
    
    fprintf('毫米波雷达上位机配置已加载\n');
    fprintf('主要配置:\n');
    fprintf('  - 串口: %s @ %d bps\n', config.serial.port, config.serial.baudrate);
    fprintf('  - 采样率: %d Hz\n', config.data.sampling_rate);
    fprintf('  - 默认布局: %dx%d\n', config.display.default_rows, config.display.default_cols);
    fprintf('  - 数据目录: %s\n', config.files.data_directory);
end

function save_config(config, filename)
    % 保存配置到文件
    if nargin < 2
        filename = 'radar_app_config.mat';
    end
    
    try
        save(filename, 'config');
        fprintf('配置已保存到: %s\n', filename);
    catch ME
        fprintf('保存配置失败: %s\n', ME.message);
    end
end

function config = load_config(filename)
    % 从文件加载配置
    if nargin < 1
        filename = 'radar_app_config.mat';
    end
    
    try
        if exist(filename, 'file')
            load(filename, 'config');
            fprintf('配置已从文件加载: %s\n', filename);
        else
            fprintf('配置文件不存在，使用默认配置\n');
            config = radar_app_config();
        end
    catch ME
        fprintf('加载配置失败: %s\n', ME.message);
        config = radar_app_config();
    end
end