function runRadarApp()
    % 毫米波雷达上位机启动脚本
    % 运行此脚本启动毫米波雷达上位机应用
    
    try
        % 检查MATLAB版本
        if verLessThan('matlab', '9.5')
            error('此应用需要MATLAB R2018b或更高版本');
        end
        
        % 清理工作空间
        clear; clc;
        
        % 显示启动信息
        fprintf('正在启动毫米波雷达上位机...\n');
        fprintf('版本: 1.0\n');
        fprintf('功能: 实时数据显示、相位解缠、FIR滤波、峰值检测\n\n');
        
        % 启动应用
        app = MillimeterWaveRadarApp;
        
        % 等待应用关闭
        waitfor(app.UIFigure);
        
        fprintf('毫米波雷达上位机已关闭\n');
        
    catch ME
        fprintf('启动失败: %s\n', ME.message);
        fprintf('请确保MATLAB版本为R2018b或更高版本\n');
    end
end