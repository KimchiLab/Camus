%% Got to script/code folder (vs temporarily add to path)
path_script = matlab.desktop.editor.getActiveFilename;
dir_script = fileparts(path_script);
cd(dir_script);

%% Load Wegiht check data
dir_colony = '\\fsmresfiles.fsm.northwestern.edu\fsmresfiles\Neurology\Kimchi_Lab\AnimalProjects';  % Only backups of the colony file live here
file_colony = 'MouseColony.xlsx';
% opts = detectImportOptions(fullfile(dir_colony, file_colony), 'Sheet', 'Injections');
% opts = setvartype(opts, "MouseID", "char");
% opts = setvartype(opts, "DateInj", "datetime");
% opts = setvaropts(opts, 'DateInj', 'InputFormat', 'yyyy/MM/dd');
% opts = setvartype(opts, "Time", "datetime");
% opts = setvaropts(opts, 'Time', 'InputFormat', 'HH:mm');
% tbl_inj = readtable(fullfile(dir_colony, file_colony), opts, 'Sheet', 'Injections');
tbl_camus = readtable(fullfile(dir_colony, file_colony), 'Sheet', 'Camus Weight Checks');
% tbl_inj.dts_inj = tbl_inj.DateInj + timeofday(tbl_inj.Time);
% tbl_inj.dts_inj.Format = 'yyyy/MM/dd HH:mm';

%% Plot weights or Nesting 
%col_weight = startsWith(tbl_camus.Properties.VariableNames, 'Weight_g_');
col_nesting = startsWith(tbl_camus.Properties.VariableNames, 'NestDay');
%plot(tbl_camus{:, col_weight}'); X
%data = tbl_camus{:, col_weight};
data = tbl_camus{:, col_nesting};
x_coords = 0:3;
plotset = struct;
plotset.groups = tbl_camus.Sex;
plotset.groups = tbl_camus(:, {'Sex', 'Group'});
% plotset.groups = tbl_camus.Run;
plotset.flag_legend = true;
plotset.plot_raster = false;
plotset.plot_individual = false;
plotset.frac_raster_vert = 0;
plotset.colors = {'red'; 'purple'; 'darkgreen'; 'darkblue'};

clf;
% PlotRastersImagePethStruct(temp_data);
[grid_raster, grid_peth, plotset] = PlotRastersImagePethStruct(data, x_coords, plotset);
axis(grid_peth, 'tight');

% Add axis labels
xlabel('Time (days)');
ylabel('Nest Score(Scale 1-5)');
% Force MATLAB to update the figure and display the axis labels
drawnow;


%% Stack weights to go from wide to tall table
 tbl_tall = stack(tbl_camus, tbl_camus.Properties.VariableNames(col_nesting), "NewDataVariableName", "Nesting");
 tokens = regexpi(string(tbl_tall.Nesting_Indicator), 'NestDay_(\d*)', 'tokens');
 tokens = vertcat(tokens{:});
 % tokens = vertcat(tokens{:});
 tbl_tall.Day = str2double(tokens);
 % tbl_tall.Run = categorical(tbl_tall.Run);


%% Linear mixed effects model
%lme = fitlme(tbl_tall, 'Weight ~ Sex + Group + Day + Sex:Group:Day + (1|ID)')

lme = fitlme(tbl_tall, 'Nesting ~ Sex + Group + Day + Sex:Group:Day + (1|ID)')
