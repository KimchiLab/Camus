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
tbl_camus(strcmpi(tbl_camus.ID, 'K0012'), :) = [];
tbl_camus(strcmpi(tbl_camus.ID, 'K0126'), :) = [];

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
    plotset.plot_var = true;
    plotset.flag_legend_n = true;

    % Clear figure and plot data
    clf;
    [grid_raster, grid_peth, plotset] = PlotRastersImagePethStruct(data, x_coords, plotset);
    axis(grid_peth, 'tight');
    xlabel('Days');
    ylabel('Nest Score');
    set(gca, 'XTick', 0:(size(data, 2) - 1));
    set(gca, 'FontSize', 12);
    drawnow;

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
else
    error('No nesting columns found to process.');
end

