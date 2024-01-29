function [axes_raster, axes_peth] = AxesPeth(num_rows, num_cols, boundaries, margins, frac_raster_vert)

if nargin < 5
    frac_raster_vert = 0.6;
end

if nargin < 3 || isempty(boundaries)
    % boundaries like axis limits: left right, bottom top
    boundaries = [0.02 0.99, 0.01 0.98];
end

if nargin < 4 || isempty(margins)
    margins = [0.1 0.2 0.05];
end

frac_margin_inter_horiz = margins(1);
frac_margin_inter_vert = margins(2);
if frac_raster_vert < 1
    frac_margin_intra_vert = margins(3);
else
    frac_margin_intra_vert = 0;
end

font_size = 9;

% Changes Text Interpreter so that underscores will print as underscores, rather than subcripts chars
set(0,'DefaultTextInterpreter','none')

% Calculate grid boundaries
total_width = diff(boundaries(1:2));
total_height = diff(boundaries(3:4));
data_left = boundaries(1);
data_top = boundaries(4);

% Calculate grid widths
putative_cell_width = total_width / (num_cols * (1 - frac_margin_inter_horiz) + (num_cols - 1) * frac_margin_inter_horiz);
cell_width = putative_cell_width * (1 - frac_margin_inter_horiz);
margin_inter_horiz = putative_cell_width * frac_margin_inter_horiz;

% Calculate grid heights
if numel(frac_raster_vert) > 1
    frac_raster_vert = sum(frac_raster_vert);
end
frac_peth_vert = 1 - (frac_raster_vert + frac_margin_intra_vert);
putative_cell_height = total_height / (num_rows * (1 - frac_margin_inter_vert) + (num_rows - 1) * frac_margin_inter_vert);
cell_height = putative_cell_height * (1 - frac_margin_inter_vert);
margin_inter_vert = putative_cell_height * frac_margin_inter_vert;
raster_height = cell_height * frac_raster_vert;
peth_height = cell_height * frac_peth_vert;
margin_intra_vert = cell_height * frac_margin_intra_vert;

% total_width / num_cols;
% cell_height = total_height / num_rows;
% 
% raster_height = height * raster_ratio_vert;
% peth_height = height - raster_height;

% incorporate margins, esp for page, between pairs, and small within pair

% margin_inter_horiz = margins(1);
% margin_inter_vert = margins(2);
% margin_intra_vert = margins(3);

% axes_raster = [];
% axes_peth = [];
clear axes_raster axes_peth
    
for i_row = 1:num_rows
    for i_col = 1:num_cols
        % position = [left bottom width height] http://www.mathworks.com/help/matlab/ref/axes-properties.html
        axes_raster(i_row, i_col) = axes('Position', ...
            [data_left + putative_cell_width * (i_col-1), ...
             data_top - (putative_cell_height * (i_row)) + margin_inter_vert + peth_height + margin_intra_vert, ...
             cell_width, ...
             raster_height]);
        set(axes_raster(i_row, i_col), 'FontSize', font_size);
        if peth_height > 0
            axes_peth(i_row, i_col) = axes('Position', ...
                [data_left + putative_cell_width * (i_col-1), ...
                 data_top - (putative_cell_height * (i_row)) + margin_inter_vert, ...
                 cell_width, ...
                 peth_height]);
            set(axes_peth(i_row, i_col), 'FontSize', font_size);
        else
            axes_peth = [];
        end
    end
end
%  	set(axes_raster, 'XTick', [], 'YTick', []);
%  	set(axes_peth, 'XAxisLocation', 'bottom', 'YAxisLocation', 'left', 'XTick', [], 'YTick', []);
%  	set(grid_raster, 'Visible', 'off', 'XTick', [], 'YTick', [], 'Box', 'off', 'YDir','reverse');
%  	set(grid_peth, 'XAxisLocation', 'bottom', 'YAxisLocation', 'left', 'FontSize', axis_font_size, 'XTickLabel', [], 'Box', 'off');

