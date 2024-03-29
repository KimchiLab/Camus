% Returns a table of all injections (tbl_inj) and the subset that match the requested conditions (tbl_sub)
function [tbl_sub, tbl_inj] = CamusIdentifyInjections(name_substance, name_lightdark, name_mouse, name_sex, name_genotype)

%% Default values
if ~exist('name_substance', 'var')
    name_substance = {'Sal', 'Scop', 'LPS'};
end
if ~exist('name_lightdark', 'var')
    name_lightdark = {'Dark'};
end

%% Load injection data
dir_colony = '\\fsmresfiles.fsm.northwestern.edu\fsmresfiles\Neurology\Kimchi_Lab\AnimalProjects';  % Only backups of the colony file live here
% file_colony = 'MouseColony.xlsx';
file_colony = 'CamusInjections.xlsx';
opts = detectImportOptions(fullfile(dir_colony, file_colony), 'Sheet', 'Injections');
opts = setvartype(opts, "MouseID", "char");
opts = setvartype(opts, "DateInj", "datetime");
opts = setvaropts(opts, 'DateInj', 'InputFormat', 'yyyy/MM/dd');
opts = setvartype(opts, "Time", "datetime");
opts = setvaropts(opts, 'Time', 'InputFormat', 'HH:mm');
tbl_inj = readtable(fullfile(dir_colony, file_colony), opts, 'Sheet', 'Injections');
tbl_inj.dts_inj = tbl_inj.DateInj + timeofday(tbl_inj.Time);
tbl_inj.dts_inj.Format = 'yyyy/MM/dd HH:mm';

%% Find relevant injections
mask_include = true(size(tbl_inj, 1), 1);
mask_include = mask_include & tbl_inj.Problem ~= 1;
mask_include = mask_include & cellfun(@numel, tbl_inj.MouseID);
if exist('name_lightdark', 'var') && numel(name_lightdark)
    mask_include = mask_include & startsWith(tbl_inj.LightDark, name_lightdark, 'IgnoreCase', true);
end
if exist('name_substance', 'var') && numel(name_substance)
    mask_include = mask_include & startsWith(tbl_inj.Substance, name_substance, 'IgnoreCase', true);
end
if exist('name_mouse', 'var') && numel(name_mouse)
    mask_include = mask_include & startsWith(tbl_inj.MouseID, name_mouse, 'IgnoreCase', true);
end
if exist('name_sex', 'var') && numel(name_sex)
    mask_include = mask_include & startsWith(tbl_inj.Sex, name_sex, 'IgnoreCase', true);
end
if exist('name_genotype', 'var') && numel(name_genotype)
    mask_include = mask_include & startsWith(tbl_inj.Genotype, name_genotype, 'IgnoreCase', true);
end
tbl_sub = tbl_inj(mask_include, :);

%% Sort rows
tbl_sub = sortrows(tbl_sub, {'MouseID', 'Substance', 'DateInj'});