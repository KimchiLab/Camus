function CamusSessionsPlannedAnalysesMixedEffects(tbl_sub, col_fixed_effects, dur_limit, str_title, col_bin_data, col_random_effect, colors)
% Window: Mean value analyses (AUC like, but mean in case data is missing)

%% Potential next edits
% 1. Zero inflation for nest / glmm / glme
% 2. support passing in multiple windows

%% Check inputs
if numel(col_fixed_effects) ~= 2
    fprintf('ERROR: %s only supports 2 fixed effects, %d were passed in!!!\n', mfilename, numel(col_fixed_effects));
    return;
end
if exist('col_random_effect', 'var')
    if iscell(col_random_effect) && numel(col_random_effect) > 1
        fprintf('ERROR: %s only supports up to 1 random effect currently, %d were passed in!!!\n', mfilename, numel(col_random_effect));
        return;
    end
end

%% Calculate mean values for the selection time window for each selected type of binned data
dts_crop = tbl_sub.dts_session + dur_limit;
for i_row = 1:height(tbl_sub)
    mask_crop = dts_crop(i_row, 1) <= tbl_sub.bin_dts_frame{i_row} & tbl_sub.bin_dts_frame{i_row} <= dts_crop(i_row, 2);
    for i_col = 1:numel(col_bin_data)
        mean_field = sprintf('mean_%s', col_bin_data{i_col}(numel('bin_')+1:end));
        tbl_sub.(mean_field)(i_row) = mean(tbl_sub{i_row, col_bin_data{i_col}}{:}(mask_crop), 'omitmissing');
    end
end

%% Analyze the mean of each column of selected binned data for the specified window using linear mixed effects models
for i_col = 1:numel(col_bin_data)
    mean_field = sprintf('mean_%s', col_bin_data{i_col}(numel('bin_')+1:end));

    formula = sprintf('%s ~ %s * %s', mean_field, col_fixed_effects{1}, col_fixed_effects{2});
    if exist('col_random_effect', 'var') && numel(col_random_effect) == 1
        formula = sprintf('%s + (1 | %s)', formula, StringFromVariousDataTypes(col_random_effect));
    end

    mdl = fitlme(tbl_sub, formula);
    fprintf('\n%s\n', str_title);
    disp(mdl.Formula);
    fprintf('%s-%s\n', dur_limit(1), dur_limit(2));
    disp(mdl.Coefficients)

    % Plot model diagnostics
    figure;
    subplot(2,2,1);
    mdl.plotResiduals;
    xlabel('Residuals')
    title(mean_field);

    subplot(2,2,2);
    r = residuals(mdl);
    histfit(r);
    xlabel('Residuals')
    title(mean_field);

    subplot(2,2,3);
    qqplot(r);
    title(mean_field);
    axis square;

    subplot(2,2,4);
    plot(fitted(mdl), residuals(mdl), 'bo')
    xlabel('Fitted Values')
    ylabel('Residuals')
    title(mean_field);

    figure;
    plotset = struct();
    plotset.y_lim = [0 1];
    plotset.density_bandwith = 0.05;
    for i_color_row = 1:size(colors, 1)
        for i_color_col = 1:size(colors, 2)
            plotset.colors{i_color_row, i_color_col} = ColorPicker(colors{i_color_row, i_color_col});
        end
    end
    [vals, plotset] = PlotTableGroupDataStruct(tbl_sub, mean_field, col_fixed_effects{1}, col_fixed_effects{2}, plotset);
end

