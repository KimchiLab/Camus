%% PATHs: Go to script/code folder (vs temporarily add to path)
cd(fileparts(matlab.desktop.editor.getActiveFilename)); % Go to script directory/folder
camus_dir = CamusDir();

%% Load Weight check data
dir_colony = '\\fsmresfiles.fsm.northwestern.edu\fsmresfiles\Neurology\Kimchi_Lab\AnimalProjects';  % Only backups of the colony file live here
file_colony = 'MouseColony.xlsx';

tbl_camus = readtable(fullfile(dir_colony, file_colony), 'Sheet', 'Camus Weight Checks');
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
    clf;
    set(gca, 'FontSize', 24);
    xlabel('Days', 'FontSize', 30, 'FontWeight', 'bold'); % Set font size for X-axis label
    ylabel('Weight (g)', 'FontSize', 30, 'FontWeight', 'bold'); % Set font size for Y-axis label
    set(gca, 'XTick', 0:numel(x_coords));
    grid on; % Add grid for better readability

    % Improve figure size for publication
    set(gcf, 'Position', [100, 100, 800, 600]); % Adjust size as needed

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
        h.LineWidth = 3;
        h.MarkerSize = 8;
    end

    % Create custom legend with larger font size
    legend_labels = strcat(string(unique_combinations.Sex), '-', string(unique_combinations.Group), ' (n=', string(unique_combinations.n), ')');
    h_legend = legend(legend_labels, 'Location', 'northwest', 'FontSize', 20); % Increased font size
    legend boxoff; % Remove legend box for cleaner look

    % Adjust axis limits dynamically
    ylim([min(data(:)) - 2, max(data(:)) + 5]); 
    xlim([-0.5, max(x_coords) + 0.5]);

    drawnow;

    % Save figure
    filename_fig = 'CamusWeightChecks';
    paper_orient = 'l';
    paper_size = [8 6];
    str_res = '-r600';
    ExportPicFullOrient(fullfile(camus_dir.fig, filename_fig), paper_orient, paper_size, str_res);
end

% Stack weights to go from wide to tall table
% tbl_tall = stack(tbl_camus, tbl_camus.Properties.VariableNames(col_weight), "NewDataVariableName", "Nesting");
% tokens = regexpi(string(tbl_tall.Nesting_Indicator), 'NestDay_(\d*)', 'tokens');
% tokens = vertcat(tokens{:});
% tokens = vertcat(tokens{:});
% tbl_tall.Day = str2double(tokens);
% tbl_tall.Run = categorical(tbl_tall.Run);
% 
% 
% % Linear mixed effects model
% lme = fitlme(tbl_tall, 'Weight ~ Sex + Group + Day + Sex:Group:Day + (1|ID)')
% 
% lme = fitlme(tbl_tall, 'Nesting ~ Sex + Group + Day + Sex:Group:Day + (1|ID)')
