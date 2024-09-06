%% PATHs: Go to script/code folder (vs temporarily add to path)
cd(fileparts(matlab.desktop.editor.getActiveFilename)); % Go to script directory/folder
camus_dir = CamusDir();

%% Load Weight check data
dir_colony = '\\fsmresfiles.fsm.northwestern.edu\fsmresfiles\Neurology\Kimchi_Lab\AnimalProjects';  % Only backups of the colony file live here
file_colony = 'MouseColony.xlsx';
% opts = detectImportOptions(fullfile(dir_colony, file_colony), 'Sheet', 'Injections');
% opts = setvartype(opts, "MouseID", "char");
% opts = setvartype(opts, "DateInj", "datetime");
% opts = setvaropts(opts, 'DateInj', 'InputFormat', 'yyyy/MM/dd');
% opts = setvartype(opts, "Time", "datetime");
% opts = setvaropts(opts, 'Time', 'InputFormat', 'HH:mm');
% tbl_session = readtable(fullfile(dir_colony, file_colony), opts, 'Sheet', 'Injections');
tbl_camus = readtable(fullfile(dir_colony, file_colony), 'Sheet', 'Camus Weight Checks');
% tbl_session.dts_session = tbl_session.DateInj + timeofday(tbl_session.Time);
% tbl_session.dts_session.Format = 'yyyy/MM/dd HH:mm';

tbl_camus = tbl_camus(strcmpi(tbl_camus.DataCompleted, 'Yes'), :);

%% Identify Weight Columns
col_weight = startsWith(tbl_camus.Properties.VariableNames, 'Weight_g_');

% Check if there are any weight columns to process
if any(col_weight)

    % Extract data for plotting
    data = tbl_camus{:, col_weight};
    x_coords = 0:(size(data, 2) - 1);

    % Set up plotting parameters
    plotset = struct;
    plotset.groups = tbl_camus(:, {'Sex', 'Group'});
    plotset.flag_legend = true;
    plotset.plot_raster = false;
    plotset.plot_individual = false;
    plotset.frac_raster_vert = 0;
    plotset.colors = {ColorPicker('tab10red'); ColorPicker('tab10orange'); ColorPicker('tab10blue'); ColorPicker('tab10cyan')};
    plotset.plot_var = false; % Disable line error plotting
    plotset.flag_legend_n = true;

    % Clear figure and plot data
    plotset.flag_legend = false; % Disable the default legend creation
    clf;
    set(gca, 'FontSize', 24);
    xlabel('Days', 'FontSize', 30); % Set font size for X-axis label
    ylabel('Weight (g)', 'FontSize', 30); % Set font size for Y-axis label
    set(gca, 'XTick', 0:numel(x_coords));
    drawnow;

    % Get unique combinations of Sex and Group
    [unique_combinations, ~, hash_combo] = unique(tbl_camus(:, {'Sex', 'Group'}), 'rows');
    for i_combo = 1:size(unique_combinations, 1)
        unique_combinations.n(i_combo) = sum(hash_combo==i_combo);
    end

    hold on;

    % Plot error bars only at data points for each combination
    for i = 1:height(unique_combinations)
        % Find data corresponding to each Sex-Group combination
        combination_idx = (hash_combo == i);
        group_data = data(combination_idx, :);

        % Calculate means and standard errors for the combination
        mean_values = mean(group_data, 1, 'omitnan');
        sem_values = std(group_data, 0, 1, 'omitnan') ./ sqrt(sum(~isnan(group_data), 1));

        % Plot the error bars only at data points
        h = errorbar(x_coords+(i-2.5)/40, mean_values, sem_values, 'o-', 'Color', plotset.colors{i}, 'MarkerFaceColor', plotset.colors{i});
        h.LineWidth = 2;
    end

    % Create custom legend
    legend_labels = strcat(string(unique_combinations.Sex), '-', string(unique_combinations.Group), ' (n=', string(unique_combinations.n), ')');
    legend_font_size = 14; % Set desired font size

    % Create colored text objects for legend
    for i = 1:height(unique_combinations)
        % Display colored text for each legend item
        text('String', legend_labels{i}, 'Color', plotset.colors{i}, 'FontSize', legend_font_size, ...
            'Units', 'normalized', 'Position', [0.05, 0.95 - 0.05 * i]); % Adjust position as needed
    end

    axis([-0.1 3.1 min(data(:)) max(data(:)) + 5]); % Adjust y-axis limits based on the data range
end


% % Stack weights to go from wide to tall table
%  tbl_tall = stack(tbl_camus, tbl_camus.Properties.VariableNames(col_weight), "NewDataVariableName", "Nesting");
%  tokens = regexpi(string(tbl_tall.Nesting_Indicator), 'NestDay_(\d*)', 'tokens');
%  tokens = vertcat(tokens{:});
%  tokens = vertcat(tokens{:});
%  tbl_tall.Day = str2double(tokens);
%  tbl_tall.Run = categorical(tbl_tall.Run);
% 
% 
% % Linear mixed effects model
% lme = fitlme(tbl_tall, 'Weight ~ Sex + Group + Day + Sex:Group:Day + (1|ID)')
% 
% lme = fitlme(tbl_tall, 'Nesting ~ Sex + Group + Day + Sex:Group:Day + (1|ID)')
