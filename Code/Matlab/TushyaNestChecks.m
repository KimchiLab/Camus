%% PATHs: Go to script/code folder (vs temporarily add to path)
cd(fileparts(matlab.desktop.editor.getActiveFilename)); % Go to script directory/folder
camus_dir = CamusDir();

%% Load Weight check data
dir_colony = '\\fsmresfiles.fsm.northwestern.edu\fsmresfiles\Neurology\Kimchi_Lab\AnimalProjects';  % Only backups of the colony file live here
file_colony = 'MouseColony.xlsx';
opts = detectImportOptions(fullfile(dir_colony, file_colony), 'Sheet', 'Camus Nest Checks Images');
opts.VariableNamingRule = 'preserve';
tbl_camus = readtable(fullfile(dir_colony, file_colony), opts);

%% Remove temporarily specific mice
%  tbl_camus(strcmpi(tbl_camus.ID, 'K0012'), :) = [];
% tbl_camus(strcmpi(tbl_camus.ID, 'K0126'), :) = [];

%% Plot weights or Nesting
col_nesting = startsWith(tbl_camus.Properties.VariableNames, 'NestDay');

% Check if there are any nesting columns to process
if any(col_nesting)

    % Extract data for plotting
    data = tbl_camus{:, col_nesting};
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
%     [grid_raster, grid_peth, plotset] = PlotRastersImagePethStruct(data, x_coords, plotset);
%     axis(grid_peth, 'tight');
    set(gca, 'FontSize', 24);
    xlabel('Days', 'FontSize', 30); % Set font size for X-axis label
    ylabel('Nest Score (1-5 scale)', 'FontSize', 30); % Set font size for Y-axis label
    set(gca, 'XTick', 0:numel(x_coords));
    set(gca, 'YTick', 1:5);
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
        combination_idx = (idx == i);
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

    axis([-0.1 3.1 1 5]);
end


%% Stack weights to go from wide to tall table
tbl_tall = stack(tbl_camus, tbl_camus.Properties.VariableNames(col_nesting), "NewDataVariableName", "Nesting");
tokens = regexpi(string(tbl_tall.Nesting_Indicator), 'NestDay(\d+)', 'tokens');
tokens = vertcat(tokens{:});
tokens = vertcat(tokens{:});

% Convert extracted tokens to numeric day values and check for correctness
extracted_days = str2double(tokens);
tbl_tall.Day = extracted_days;

% Debugging info
disp('Debugging info: First few rows of tbl_tall:');
disp(head(tbl_tall));
disp('Extracted days:');
disp(extracted_days);

% Ensure proper data types for key columns
tbl_tall.Nesting = double(tbl_tall.Nesting);
tbl_tall.Sex = categorical(tbl_tall.Sex);
tbl_tall.Group = categorical(tbl_tall.Group);
tbl_tall.ID = categorical(tbl_tall.ID);

% Diagnostic: Display the first few rows of tbl_tall after Day assignment
disp('First few rows of tbl_tall after Day assignment:');
disp(head(tbl_tall));

% Check for NaN values in key columns
key_columns = {'Nesting', 'Sex', 'Group', 'Day', 'ID'};
for col = key_columns
    fprintf('Number of NaNs in %s: %d\n', col{1}, sum(ismissing(tbl_tall.(col{1}))));
end

% Remove rows with any missing values
tbl_tall = rmmissing(tbl_tall);

%% Linear mixed effects model
if height(tbl_tall) > 0
    lme = fitlme(tbl_tall, 'Nesting ~ Sex + Group + Day + Sex:Group:Day + (1|ID)');
else
    error('No usable observations remain after removing rows with missing values.');
end

