% Plots the mean and standard error of a matrix
% mean and variance estimates will be taken down the columns,
% ie for spike matrix, trials should be in rows
%
% Can call this function several times in a row to
% plot multiple lines on top of each other with multiples colors
%
% Inputs:
%  data = matrix of data, eg smooth spike trains (required)
%  color = color of desired plot (optional, default = black)
%  x_coords = coordinates of the data (optional, default = 1:#columns)
%
% Coded by eyal in early 2007

function [h_line, h_patch, mid_data, err_data] = PlotMeanErrAxis(ax, data, color, x_coords, plotset)

if numel(ax) ~= 1 || ~isgraphics(ax)
    ax = gca;
    data = ax;
    if nargin > 1
        color = data;
        if nargin > 2
            x_coords = color;
            if nargin > 3
                plotset = x_coords;
            end
        end
    end
    
end

%% Check size of input arguments: currently ignores NaN, does not try to plot and skips these points
if sum(~isnan(data(:))) == 0
    h_line = []; h_patch = []; mid_data = []; err_data = [];
    return
end

% Invert as needed, should be organized in rows
if size(data, 1) > 1 && size(data, 2) == 1
    data = data';
end
[num_rows, num_cols] = size(data);

if nargin < 3 || isempty(x_coords)
    x_coords = 1:num_cols;
end
if nargin < 2 || isempty(color)
    color = [0 0 0];
end

%% Find central tendency of data, ignore NaN's
if exist('plotset', 'var') && isfield(plotset, 'midtype') && strcmp(plotset.midtype, 'median')
    mid_data = nanmedian(data, 1);
else
    mid_data = nanmean(data, 1);
end

%% If appropriate, calculate variance type measure
num_data = sum(~isnan(data), 1); % in case only 1 row, clearly specify direction
mask = num_data > 0;
mid_data = mid_data(mask);
x_valid = x_coords(mask);
x_valid = x_valid(:)';
val_alpha = 0.2;
if num_rows <= 1
    h_patch = NaN;
    err_data = nan(size(data));
elseif exist('plotset', 'var') && isfield(plotset, 'flag_var') && plotset.flag_var == false
    h_patch = NaN;
    err_data = nan(size(data));
else
    if exist('plotset', 'var') && isfield(plotset, 'midtype') && strcmp(plotset.midtype, 'median')
        per_25 = prctile(data, 25);
        per_25 = per_25(mask);
        per_75 = prctile(data, 75);
        per_75 = per_75(mask);
        
        % plot variance in background, so that central tendency falls on top
        h_patch = patch(ax, [x_valid, fliplr(x_valid)], [per_25, fliplr(per_75)], color);
        set(h_patch, 'EdgeColor', 'none', 'FaceAlpha', val_alpha); % becomes opaque on export
        % 	set(h_patch, 'EdgeColor', 'none'); % Face Alpha turns off rasters axis?
        
    else
        std_data = std(data, 'omitnan');
        err_data = std_data ./ (num_data .^ 0.5);
        err_data =  err_data(mask);
        
        % plot variance in background, so that central tendency falls on top
        if numel(x_valid) ==  1
            x_margin = 0.01 * median(diff(x_coords));
            x_valid = x_valid + [0-x_margin, x_margin];
            mid_data = repmat(mid_data, 1, 2);
            err_data = repmat(err_data, 1, 2);
        end
        h_patch = patch(ax, [x_valid, fliplr(x_valid)], [mid_data - err_data, fliplr(mid_data+err_data)], color);
        set(h_patch, 'EdgeColor', 'none', 'FaceAlpha', val_alpha); % becomes opaque on export
        % 	set(h_patch, 'EdgeColor', 'none'); % Face Alpha turns off rasters axis?
    end
end

%% Plot central tendency
line_width = 1;
hold on; % in case plotting on top of previous data
h_line = plot(ax, x_valid, mid_data, '-');
set(h_line, 'Color', color, 'LineWidth', line_width);
