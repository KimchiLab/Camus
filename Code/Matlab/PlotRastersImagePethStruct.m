% function [grid_raster, grid_peth, plotset] = PlotRastersImagePethStruct(data, x_coords, plotset, grid_raster, grid_peth)
% plotting function for rasters and peths
% will plot rasters in top panel, peths in bottom panel
%
% Must give:
% data: matrix of size trials x bins
%
% Can also give:
% plotset: Various settings for how to plot & how the data was made
%
% Rasters and peths are separated by colors for each group
% Rasters can be sorted within each group by plotset.sort_vals
%
% eyk 2020.03

function [grid_raster, grid_peth, plotset] = PlotRastersImagePethStruct(data, x_coords, plotset, grid_raster, grid_peth)

%% Check data
if nargin < 3
    plotset = struct;
end

if isempty(data) || sum(~isnan(data(:))) == 0 || ...
        (isfield(plotset, 'mask_data') && ~isempty(plotset.mask_data) && sum(plotset.mask_data) == 0)
    fprintf('No raster data\n');
    if ~exist('grid_raster', 'var') || isempty(grid_raster) || ~exist('grid_peth', 'var') || isempty(grid_peth)
        grid_raster = [];
        grid_peth = [];
    end
    return;
end

if CheckValidStructField(plotset, 'groups')
    groups = plotset.groups;
else
    groups = ones(size(data,1),1);
end
if ~CheckValidStructField(plotset, 'groups_spec')
    plotset.groups_spec = [];
end
if ~CheckValidStructField(plotset, 'flag_n_equal')
    plotset.flag_n_equal = false;
end
if ~CheckValidStructField(plotset, 'flag_n')
    plotset.flag_n = true;
end
if ~CheckValidStructField(plotset, 'legend_loc')
    plotset.legend_loc = 'NorthWest';
end
if ~CheckValidStructField(plotset, 'legend_font_size')
    plotset.legend_font_size = 10;
end
if ~CheckValidStructField(plotset, 'flag_legend')
    plotset.flag_legend = false;
end
if ~CheckValidStructField(plotset, 'colorbar_scale')
    plotset.colorbar_scale = 0.3;
end
if CheckValidStructField(plotset, 'sort_vals')
    sort_vals = plotset.sort_vals;
else
    sort_vals = 1:size(data, 1);
    plotset.plot_sort_vals = false;
    plotset.flag_sort = false;
end
if ~CheckValidStructField(plotset, 'flag_sort')
    plotset.flag_sort = false;
end
if ~CheckValidStructField(plotset, 'flag_text_raster_labels')
    plotset.flag_text_raster_labels = false;
end
if ~CheckValidStructField(plotset, 'text_raster_fontsize')
    plotset.text_raster_fontsize = 6;
end
if ~CheckValidStructField(plotset, 'y_lim')
    plotset.y_lim = [0 Inf];
end
if ~CheckValidStructField(plotset, 'y_lim_type')
    plotset.y_lim_type = 'l';
end
if ~CheckValidStructField(plotset, 'label_x')
    plotset.label_x = 'Time (sec)';
end
if ~CheckValidStructField(plotset, 'label_y_peth')
    plotset.label_y_peth = '';
end
if ~CheckValidStructField(plotset, 'plot_sort_vals')
    plotset.plot_sort_vals = false;
end
if ~CheckValidStructField(plotset, 'c_lim')
    plotset.c_lim = [];
end
if ~CheckValidStructField(plotset, 'c_lim_percentile')
    plotset.c_lim_percentile = 1;
end
if ~CheckValidStructField(plotset, 'line_width_sep')
    plotset.line_width_sep = 2;
end
if ~CheckValidStructField(plotset, 'line_color_sep')
    plotset.line_color_sep = ColorPicker('gray');
end
if numel(plotset.line_color_sep) == 1
    plotset.line_color_sep = repmat(plotset.line_color_sep, 1, 3);
end
if ~CheckValidStructField(plotset, 'flag_legend_n')
    plotset.flag_legend_n = false;
end
if ~CheckValidStructField(plotset, 'frac_raster_vert')
    plotset.frac_raster_vert = 0.5;
end

% Crop data if a mask is given
if CheckValidStructField(plotset, 'mask_data')
    data = data(plotset.mask_data, :);
    groups = groups(plotset.mask_data, :);
    sort_vals = sort_vals(plotset.mask_data);
end
[num_trials, num_bins] = size(data);

if ~CheckValidStructField(plotset, 'colormap')
    plotset.colormap = colormap('parula');
end
if ~CheckValidStructField(plotset, 'colors')
    plotset.colors = {
        ColorPicker('red');
        ColorPicker('blue');
        ColorPicker('turquoise');
        ColorPicker('magenta');
        ColorPicker('black');
        ColorPicker('green');
        ColorPicker('orange');
        };
elseif iscell(plotset.colors) && ischar(plotset.colors{1})
    for i_color = 1:numel(plotset.colors)
        plotset.colors{i_color} = ColorPicker(plotset.colors{i_color});
    end
end
num_colors = size(plotset.colors,1);

if exist('x_coords', 'var') && ~isempty(x_coords)
    x_coords = x_coords(:)';
else
    x_coords = 1:num_bins;
end

if CheckValidStructField(plotset, 'plot_sort_vals')
    if ~CheckValidStructField(plotset, 'sort_marker_size')
        plotset.sort_marker_size = 3;
    end
    if ~CheckValidStructField(plotset, 'sort_marker_type')
        plotset.sort_marker_type = 's';
    end
    if ~CheckValidStructField(plotset, 'sort_marker_color')
        plotset.sort_marker_color = repmat(0.01, 1, 3);
    end
end

if size(groups, 1) ~= num_trials
    fprintf('Number of group labels (%d) does not match number of pieces of data (%d) in %s\n', size(groups, 1), num_trials, mfilename);
    if (~exist('grid_raster', 'var') || isempty(grid_raster)) && (~exist('grid_peth', 'var') || isempty(grid_peth))
        grid_raster = [];
        grid_peth = [];
    end
    return;
end

if ~CheckValidStructField(plotset, 'x_lim')
    if CheckValidStructField(plotset, 'crop_sec')
        plotset.x_lim = plotset.crop_sec;
    elseif CheckValidStructField(plotset, 'crop_x')
        plotset.x_lim = plotset.crop_x;
    else
        plotset.x_lim = x_coords([1 end]);
    end
end

if ~CheckValidStructField(plotset, 'line_width')
    plotset.line_width = 2;
end

if ~CheckValidStructField(plotset, 'opacity')
    plotset.opacity = 1;
end

if ~CheckValidStructField(plotset, 'flag_legend_reverse')
    plotset.flag_legend_reverse = false;
end

if ~isfield(plotset, 'font_size')
    plotset.font_size = 7;
end
if ~isfield(plotset, 'plot_raster')
    plotset.plot_raster = true;
end

% Track mid data limits
plotset.mid_data_max = -inf;
plotset.mid_data_min = inf;

%% figure settings
% clf;
if ((~exist('grid_peth', 'var') || isempty(grid_peth)) && plotset.frac_raster_vert < 1) || ...
        (plotset.plot_raster && (~exist('grid_raster', 'var') || isempty(grid_raster)))
    if ~CheckValidStructField(plotset, 'boundaries')
        plotset.boundaries = [0.08 0.99 0.08 0.92];
    end
    if ~CheckValidStructField(plotset, 'margins')
        plotset.margins = [0.03 0.03 0.03];
    end
    if ~CheckValidStructField(plotset, 'frac_raster_vert')
        plotset.frac_raster_vert = 0.6;
    end

    [grid_raster, grid_peth] = AxesPeth(1, 1, plotset.boundaries, plotset.margins, plotset.frac_raster_vert);
end
if ~exist('grid_peth', 'var')
    grid_peth = [];
end

if islogical(groups)
    groups = double(groups);
end

if isnumeric(groups)
    if size(groups, 2) > 1
        [group_names, idx_group, group_hash] = unique(groups, 'rows');
    else
        [group_names, idx_group, group_hash] = unique(groups);
    end
    if sum(isnan(group_names))
        group_names(isnan(group_names)) = [];
        group_hash(isnan(groups)) = NaN;
    end
    group_names = num2str(group_names);
elseif ~iscell(groups)
    %     [group_names, idx_group, group_hash] = unique(groups, 'rows', 'stable'); % By first appearance
    [group_names, idx_group, group_hash] = unique(groups, 'rows'); % Alphabetical
elseif iscell(groups)
    % Check if group names are prespecified for order in relationship to colors
    if ~isempty(plotset.groups_spec)
        group_names = plotset.groups_spec;
        [~, group_hash] = ismember(groups, plotset.groups_spec); % What if not matched?
        if sum(0 == group_hash)
            fprintf('Unmatched group in %s\n', mfilename);
            return;
        end
    else
        [group_names, idx_group, group_hash] = unique(groups); % Matlab R2020a: rows not supported for cell?
        % Natural sort more likely to be meaningful than straight sort
        [s, idx_sort] = sort_nat(group_names);
        group_names = group_names(idx_sort);
        temp_hash = group_hash;
        for i_group = 1:numel(group_names)
            group_hash(temp_hash == i_group) = find(idx_sort==i_group);
        end
    end
else
    %     [group_names, idx_group, group_hash] = unique(groups, 'stable');
    [group_names, idx_group, group_hash] = unique(groups, 'rows');
end
[freqs, names, group_counts] = GroupFreqs(group_hash(:));
if sum(isnan(names))
    group_counts(isnan(names)) = [];
end
num_groups = max(group_hash(:));
cum_groups = cumsum(group_counts(:));
y_vals = [[1; 1+cum_groups(1:num_groups-1)], cum_groups];
if num_groups > 1
    if CheckValidStructField(plotset, 'group_str')
        if size(plotset.group_str, 1) == 1 && size(plotset.group_str, 2) > 1
            plotset.group_str = plotset.group_str(:);
        elseif numel(plotset.group_str) == numel(plotset.groups)
            temp_group_str = plotset.group_str;
            plotset.group_str = plotset.group_str(idx_group);
        end
    elseif ~CheckValidStructField(plotset, 'group_str') || isempty(plotset.group_str)
        plotset.group_str = cell(num_groups, 1);
    end
end

% As of R2023b: https://www.mathworks.com/help/matlab/ref/imagesc.html
% Now you can specify the x and y arguments as datetime, duration, or categorical coordinate values. Previously, only numeric and logical coordinate values were supported.
ver_matlab = ver('Matlab');
date_matlab = datetime(ver_matlab.Date);
if isduration(x_coords) && date_matlab < datetime(2023,01,01)
    % Need to convert duration to numbers
    fprintf('Can not display images in Matlab %s using durations. Converted to hours.\n', ver_matlab.Release);
    img_raster_x_coords = hours(x_coords);
    img_raster_x_lim = hours(plotset.x_lim);
else
    img_raster_x_coords = x_coords;
    img_raster_x_lim = plotset.x_lim;
end


%% Plot data
h_line = zeros(num_groups, 1);
y_tick_labels = cell(num_groups, 1);
if isnumeric(plotset.colors)
    plotset.colors = mat2cell(plotset.colors, ones(size(plotset.colors, 1), 1), 3);
elseif iscell(plotset.colors) && ischar(plotset.colors{1})
    for i_color = 1:numel(plotset.colors)
        plotset.colors{i_color} = ColorPicker(plotset.colors{i_color});
    end
end
if max([plotset.colors{:}] > 1)
    for i_color = 1:numel(plotset.colors)
        plotset.colors{i_color} = plotset.colors{i_color} / 255;
    end
end
num_in_group = nan(num_groups, 1);
for i_group = 1:num_groups
    color = plotset.colors{1+mod(i_group-1, num_colors)};
    mask_group = group_hash == i_group;
    temp_data = full(data(mask_group, :));

    y_coords = y_vals(i_group,1):y_vals(i_group,2);
    if plotset.flag_sort
        [temp_vals, sort_order] = sort(sort_vals(mask_group));
    else
        temp_vals = sort_vals(mask_group);
        sort_order = 1:sum(mask_group);
    end

    % Set NaN as transparent: https://www.mathworks.com/matlabcentral/answers/81938-set-nan-as-another-color-than-default-using-imagesc
    imAlpha = ones(size(temp_data));
    imAlpha(isnan(temp_data)) = 0;
    %     set(grid_raster, 'color', zeros(1,3)); % Background Black
    %     set(grid_raster, 'color', ones(1,3)); % Background White
    %     temp_img = temp_data;
    %     margin_nan = -1;
    %     if sum(isnan(temp_data(:)))
    %         temp_img(isnan(temp_img)) = min(temp_data(:)) + margin_nan;
    %     end

    % Setup to crop peri-event data
    mask_x = img_raster_x_lim(1) <= img_raster_x_coords & img_raster_x_coords <= img_raster_x_lim(2);
    %     x_coords = x_coords(mask_x);

    if ~CheckValidStructField(plotset, 'group_str') || isempty(plotset.group_str) || numel(plotset.group_str) < i_group || isempty(plotset.group_str{i_group})
        if iscell(group_names)
            %             plotset.group_str{i_group, :} = sprintf('%s', group_names{i_group});
            plotset.group_str{i_group} = sprintf('%s', group_names{i_group});
        elseif istable(group_names)
            temp_name = group_names{i_group, :};
            if isnumeric(temp_name)
                plotset.group_str{i_group, :} = sprintf('%s ', StringFromVariousDataTypes(group_names{i_group, :}));
            elseif iscell(temp_name)
                plotset.group_str{i_group, :} = sprintf('%s ', group_names{i_group, :}{:});
            else
                plotset.group_str{i_group, :} = sprintf('%s ', group_names{i_group, :}{:});
            end                
        elseif islogical(group_names(1))
            plotset.group_str{i_group, :} = sprintf('%s ', group_names(i_group, :));
        else
            plotset.group_str{i_group} = sprintf('%s ', group_names(i_group, :));
        end
    end
    if ' ' == plotset.group_str{i_group}(end)
        plotset.group_str{i_group} = plotset.group_str{i_group}(1:end-1);
    end
    num_in_group(i_group) = numel(y_coords);
    if num_groups == 1
        if plotset.flag_n
            y_tick_labels{i_group} = sprintf('n=%d', num_in_group(i_group));
        else
            y_tick_labels{i_group} = sprintf('');
        end
    else
        if plotset.flag_n_equal
            y_tick_labels{i_group} = sprintf('%s (n=%d)', plotset.group_str{i_group}, num_in_group(i_group));
        elseif plotset.flag_n
            y_tick_labels{i_group} = sprintf('%s (%d)', plotset.group_str{i_group}, num_in_group(i_group));
        else
            y_tick_labels{i_group} = sprintf('%s', plotset.group_str{i_group});
        end
    end

    % RASTER PLOT
    if ~plotset.plot_raster
        set(grid_raster, 'Visible', 'off');
    else
        hold(grid_raster, 'on');
        imagesc(grid_raster, img_raster_x_coords(mask_x), y_coords, temp_data(sort_order, mask_x), 'AlphaData', imAlpha(sort_order, mask_x)); % Plot in sorted order %%%
        if i_group < num_groups
            h = line(grid_raster, img_raster_x_lim, repmat(y_vals(i_group, end)+0.5, 2, 1));
            set(h, 'Color', plotset.line_color_sep, 'LineStyle', '-', 'LineWidth', plotset.line_width_sep);
        end

        if plotset.plot_sort_vals
            % Plot sort vals (if RTs)
            plotset.h_sort = plot(grid_raster, temp_vals, y_coords, 'k.');
            set(plotset.h_sort, 'MarkerSize', plotset.sort_marker_size);
            set(plotset.h_sort, 'Marker', plotset.sort_marker_type);
            set(plotset.h_sort, 'Color', plotset.sort_marker_color);
        else
            plotset.h_sort = [];
        end
        if plotset.flag_text_raster_labels
            temp_txt = plotset.text_raster_labels(mask_group);
            for i_row = 1:sum(mask_group)
                h_text = text(grid_raster, img_raster_x_lim(end), y_coords(i_row), StringFromVariousDataTypes(temp_txt(i_row)));
                h_text.FontSize = 6;
            end
        end
    end

    % PETH PLOT: Axes already active from last call during AxesPeth? But what if multiple prior peths?
    %     axes(grid_peth); % Need grid/axis active for PlotMedIQR or PlotMeanErr: eliminated this in future changes
    if ~isempty(grid_peth)
        hold(grid_peth, 'on');
        if CheckValidStructField(plotset, 'smooth_win')
            temp_data = SmoothRows(temp_data, plotset.smooth_win);
        end
        %     temp_data = temp_data(:, mask_x); % Do after smoothing % dont'save

        if CheckValidStructField(plotset, 'plot_individual') && plotset.plot_individual
            % Matlab will swap dimensions if the data is a square matrix,
            % so temp transpose
            if size(temp_data, 1) == size(temp_data, 2)
                h_individual = plot(grid_peth, x_coords(mask_x), temp_data(:, mask_x)');
            else
                h_individual = plot(grid_peth, x_coords(mask_x), temp_data(:, mask_x));
            end
            set(h_individual, 'Color', color);
            if ~CheckValidStructField(plotset, 'line_width_indy')
                plotset.line_width_indy = plotset.line_width/4;
            end
            set(h_individual, 'LineWidth', plotset.line_width_indy);
            if ~CheckValidStructField(plotset, 'opacity_indy')
                plotset.opacity_indy = plotset.opacity/2;
            end
            if plotset.opacity_indy < 1
                for i_h = 1:numel(h_individual)
                    h_individual(i_h).Color(4) = plotset.opacity_indy;
                end
            end
        end

        if CheckValidStructField(plotset, 'central') && strcmp(plotset.central, 'median')
            % Currently does not return mid_data info
            h_temp = PlotMedIQRAxis(grid_peth, temp_data(:, mask_x), color, x_coords(mask_x));
        else
            if CheckValidStructField(plotset, 'plot_var') && plotset.plot_var
                [h_temp, h_patch, mid_data, err_data] = PlotMeanErrAxis(grid_peth, temp_data(:, mask_x), color, x_coords(mask_x));
                set(h_temp, 'LineWidth', plotset.line_width);
            else
                mid_data = mean(temp_data(:, mask_x), 1, 'omitnan');
                h_temp = plot(grid_peth, x_coords(mask_x), mid_data);
                set(h_temp, 'Color', color);
                set(h_temp, 'LineWidth', plotset.line_width);
                if plotset.opacity < 1
                    h_temp.Color(4) = plotset.opacity;
                end
            end
            plotset.mid_data_max = max([plotset.mid_data_max; mid_data(:)]);
            plotset.mid_data_min = min([plotset.mid_data_min; mid_data(:)]);
        end
        %%% What is implication of this for empty, will skip/crop essentially
        if isempty(h_temp)
            h_line(i_group) = NaN;
        else
            h_line(i_group) = h_temp;
        end
    end
end

% Overall raster figure settings
xlim(grid_raster, img_raster_x_lim)
ylim(grid_raster, [0.5 num_trials+0.5]);
% Set YTicks, group labels
set(grid_raster, 'YTick', mean(y_vals, 2));
set(grid_raster, 'YDir', 'reverse');

% Legend is quite slow
if plotset.flag_legend
    idx = find(~isnan(h_line));
    if plotset.flag_legend_reverse
        idx = idx(end:-1:1);
    end
    if CheckValidStructField(plotset, 'group_str')
        if iscell(plotset.group_str)
            temp_text = plotset.group_str(idx);
            temp_text = temp_text(:);
        else
            temp_text = plotset.group_str(idx, :);
        end
        if plotset.flag_legend_n
            for i_h = 1:size(temp_text, 1)
                temp_text{i_h} = sprintf('%s (n=%d)', temp_text{i_h}, num_in_group(idx(i_h)));
            end
        end
    else
        temp_text = cellstr(y_tick_labels);
    end
    % plotset.h_legend = legend(h_line(idx), temp_text, 'Location', plotset.legend_loc, 'Box', 'off');
    [plotset.h_legend, plotset.h_legend_icons, plotset.h_legend_plots, plotset.h_legend_text] = legend(h_line(idx), temp_text, 'Location', plotset.legend_loc, 'Box', 'off', 'Interpreter', 'none', 'FontSize', plotset.legend_font_size);
else
    plotset.h_legend = [];
end

% Adjust colormap (can also do in parent function)
% ColormapParula;
% ColormapCoolWarm;
%     caxis([-5 5]);
if numel(plotset.c_lim_percentile) == 1 && 0 <= plotset.c_lim_percentile && plotset.c_lim_percentile < 100
    plotset.c_lim = [prctile(data(:), plotset.c_lim_percentile), prctile(data(:), 100 - plotset.c_lim_percentile)];
    if diff(plotset.c_lim) <= 0
        plotset.c_lim = [prctile(data(:), 1), prctile(data(:), 100 - 1)];
    end
    if diff(plotset.c_lim) <= 0
        plotset.c_lim = [min(data(:)), max(data(:))];
    end
    if diff(plotset.c_lim) <= 0
        plotset.c_lim = min(data(:)) + [0 eps];
    end
end
if isempty(plotset.c_lim)
    plotset.c_lim = [prctile(data(:), 1), prctile(data(:), 99)];
end
if numel(grid_raster)
    clim(grid_raster, plotset.c_lim);
end
colormap(grid_raster, plotset.colormap);

% Line at time 0
% if x_coords(1) < 0 && 0 < x_coords(end)
%     h = line([0 0], [0.5 size(data,1)+0.5]);
%     set(h, 'Color', ColorPicker('gray'));
% end


% Overall peth figure settings
% if plotset.y_lim_type(1) == 'p'
%     % Do after cropping above)--but ideally across all groups but just peths, not rasters too?
% end
if ~isempty(grid_peth)
    % axis(grid_peth, [plotset.x_lim, plotset.y_lim]);
    xlim(grid_peth, plotset.x_lim);
    ylim(grid_peth, plotset.y_lim);
    xlabel(grid_peth, plotset.label_x);
    ylabel(grid_peth, plotset.label_y_peth);
end
set(grid_raster, 'YTickLabel', y_tick_labels);

% Restrict view to mid_data? address in parent function if desired
1;

% Adjust fonts
set([grid_raster, grid_peth], 'FontSize', plotset.font_size);

% Add colorbar
if CheckValidStructField(plotset, 'colorbar') && plotset.colorbar && plotset.plot_raster
    plotset.h_colorbar_raster = colorbar(grid_raster);
    if ~isempty(grid_peth)
        plotset.h_colorbar_peth = colorbar(grid_peth);
    end
    set([plotset.h_colorbar_raster, plotset.h_colorbar_peth], 'FontSize', 6, 'Box', 'on');
    plotset.h_colorbar_peth.Visible = 'off';
    if CheckValidStructField(plotset, 'colorbar_scale') && plotset.colorbar_scale ~= 1
        pause(0.001); % Otherwise colorbar not fully set yet: how short can I make this? Was 0.1
        ColorbarScaleWidth(grid_raster, plotset.h_colorbar_raster, plotset.colorbar_scale);
        if ~isempty(grid_peth)
            ColorbarScaleWidth(grid_peth, plotset.h_colorbar_peth, plotset.colorbar_scale);
        end
    end
end

if isfield(plotset, 'scale_x') && strcmpi(plotset.scale_x, 'log')
    set([grid_raster, grid_peth], 'XScale', 'log');
end


% Legend is quite slow
if plotset.flag_legend
    % Adjust legend properties, after setting figure font size
    % Shrink legend: Make lines half as wide
    % plotset.h_legend = LegendScale(plotset.h_legend);
    plotset.h_legend.FontSize = 6;
    objhl_line = findobj(plotset.h_legend_icons, 'type', 'line');
    for i_obj = 1:numel(objhl_line)
        temp_x = objhl_line(i_obj).XData;
        if 2 == numel(temp_x)
            dist_adjust = 0.5 * diff(temp_x); % assume same all
            if contains(plotset.legend_loc, 'West')
                temp_x(2) = temp_x(1) + dist_adjust;
            else
                temp_x(1) = temp_x(2) - dist_adjust;
            end
            objhl_line(i_obj).XData = temp_x;
            objhl_line(i_obj).LineWidth = 2 * plotset.line_width;
        elseif 1 == numel(temp_x)
            % may need to adjust single lines/marker positions? later
        end
    end
    % adjust text if left/West aligned
    if contains(plotset.legend_loc, 'West')
        objhl_text = findobj(plotset.h_legend_icons, 'type', 'Text');
        for i_obj = 1:numel(objhl_text)
            temp_x = objhl_text(i_obj).Position(1) - dist_adjust;
            objhl_text(i_obj).Position(1) = temp_x;
        end
    end
    
    if sum(strcmp(properties(plotset.h_legend), 'AutoUpdate'))
        plotset.h_legend.AutoUpdate = 'off'; % Legends would otherwise auto update in R2017a and newer
    end
end
