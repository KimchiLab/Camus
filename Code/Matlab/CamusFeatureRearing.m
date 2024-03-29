% CamusFeatureRearing
% Rearing: When is mouse rearing: 
% Head out of frame but lower body still in frame, esp at edge
% Or head in frame but lower body not: standing up in center

clear all;
clc;

dir_file = 'C:\Temp';
file_name = 'K0137_20240215-222033_Cam03DLC_resnet50_CamusDec22shuffle3_900000.csv';
tic;
tbl_dlc = DlcLoadCsv(fullfile(dir_file, file_name));
toc;


%% Analyze Rearing
% Find mouse "center", just average all valid points and carry forward or interpolate when all NaN
p_thresh = 0.9;
str_mouse_part = {'Nosetip', 'EyeR', 'EyeL', 'EaroutsideR', 'EaroutsideL', 'Neck', 'CenterR', 'CenterC', 'CenterL', 'ThighR', 'ThighL', 'TailBase'};
idx_mouse_part = find(startsWith(tbl_dlc.Properties.VariableNames, str_mouse_part, 'IgnoreCase', true));
temp_mouse_part = tbl_dlc{:, idx_mouse_part};
temp_mouse_part = reshape(temp_mouse_part, size(temp_mouse_part, 1), 3, numel(idx_mouse_part)/3);
mask_invalid = temp_mouse_part(:, 3, :) < p_thresh;
mask_invalid = repmat(mask_invalid, [1 3 1]);
temp_mouse_part(mask_invalid) = NaN;
MouseCenter_x = mean(squeeze(temp_mouse_part(:, 1, :)), 2, 'omitnan');
MouseCenter_y = mean(squeeze(temp_mouse_part(:, 2, :)), 2, 'omitnan');

str_mouse_part = {'Nosetip', 'EyeR', 'EyeL', 'EaroutsideR', 'EaroutsideL', 'Neck'};
idx_mouse_part = find(startsWith(tbl_dlc.Properties.VariableNames, str_mouse_part, 'IgnoreCase', true));
temp_mouse_part = tbl_dlc{:, idx_mouse_part};
temp_mouse_part = reshape(temp_mouse_part, size(temp_mouse_part, 1), 3, numel(idx_mouse_part)/3);
mask_invalid = temp_mouse_part(:, 3, :) < p_thresh;
mask_invalid = repmat(mask_invalid, [1 3 1]);
temp_mouse_part(mask_invalid) = NaN;
MouseHead_x = mean(squeeze(temp_mouse_part(:, 1, :)), 2, 'omitnan');
MouseHead_y = mean(squeeze(temp_mouse_part(:, 2, :)), 2, 'omitnan');

str_mouse_part = {'CenterR', 'CenterC', 'CenterL', 'ThighR', 'ThighL', 'TailBase'};
idx_mouse_part = find(startsWith(tbl_dlc.Properties.VariableNames, str_mouse_part, 'IgnoreCase', true));
temp_mouse_part = tbl_dlc{:, idx_mouse_part};
temp_mouse_part = reshape(temp_mouse_part, size(temp_mouse_part, 1), 3, numel(idx_mouse_part)/3);
mask_invalid = temp_mouse_part(:, 3, :) < p_thresh;
mask_invalid = repmat(mask_invalid, [1 3 1]);
temp_mouse_part(mask_invalid) = NaN;
MouseBody_x = mean(squeeze(temp_mouse_part(:, 1, :)), 2, 'omitnan');
MouseBody_y = mean(squeeze(temp_mouse_part(:, 2, :)), 2, 'omitnan');

% See whole face?
str_mouse_part = {'Nosetip', 'EyeR', 'EyeL', 'EarinsideR', 'EarinsideL', 'EaroutsideR', 'EaroutsideL'};
idx_mouse_part = find(startsWith(tbl_dlc.Properties.VariableNames, str_mouse_part, 'IgnoreCase', true));
temp_mouse_part = tbl_dlc{:, idx_mouse_part};
temp_mouse_part = reshape(temp_mouse_part, size(temp_mouse_part, 1), 3, numel(idx_mouse_part)/3);
mask_invalid = temp_mouse_part(:, 3, :) < p_thresh;
mask_invalid = repmat(mask_invalid, [1 3 1]);
temp_mouse_part(mask_invalid) = NaN;
valid_individual_parts = squeeze(~isnan(temp_mouse_part(:, 3, :)));
mask_face = sum(valid_individual_parts, 2) >= size(valid_individual_parts, 2) - 1;

%% Mask Rear
mask_rear = (isnan(MouseHead_x) & ~isnan(MouseBody_x)) | ...
            (~isnan(MouseHead_x) & isnan(MouseBody_x)) | ...
            mask_face;


%% Analyze Feeding
% Find Hopper
p_thresh = 0.9;
str_mouse_part = {'FoodHopperN'};
idx_mouse_part = find(startsWith(tbl_dlc.Properties.VariableNames, str_mouse_part, 'IgnoreCase', true));
temp_mouse_part = tbl_dlc{:, idx_mouse_part};
temp_mouse_part = reshape(temp_mouse_part, size(temp_mouse_part, 1), 3, numel(idx_mouse_part)/3);
mask_invalid = temp_mouse_part(:, 3, :) < p_thresh;
mask_invalid = repmat(mask_invalid, [1 3 1]);
temp_mouse_part(mask_invalid) = NaN;
FoodHopperN_x = mean(squeeze(temp_mouse_part(:, 1, :)), 2, 'omitnan');
FoodHopperN_y = mean(squeeze(temp_mouse_part(:, 2, :)), 2, 'omitnan');

str_mouse_part = {'FoodHopperS'};
idx_mouse_part = find(startsWith(tbl_dlc.Properties.VariableNames, str_mouse_part, 'IgnoreCase', true));
temp_mouse_part = tbl_dlc{:, idx_mouse_part};
temp_mouse_part = reshape(temp_mouse_part, size(temp_mouse_part, 1), 3, numel(idx_mouse_part)/3);
mask_invalid = temp_mouse_part(:, 3, :) < p_thresh;
mask_invalid = repmat(mask_invalid, [1 3 1]);
temp_mouse_part(mask_invalid) = NaN;
FoodHopperS_x = mean(squeeze(temp_mouse_part(:, 1, :)), 2, 'omitnan');
FoodHopperS_y = mean(squeeze(temp_mouse_part(:, 2, :)), 2, 'omitnan');

str_mouse_part = {'Nosetip'};
idx_mouse_part = find(startsWith(tbl_dlc.Properties.VariableNames, str_mouse_part, 'IgnoreCase', true));
temp_mouse_part = tbl_dlc{:, idx_mouse_part};
temp_mouse_part = reshape(temp_mouse_part, size(temp_mouse_part, 1), 3, numel(idx_mouse_part)/3);
mask_invalid = temp_mouse_part(:, 3, :) < p_thresh;
mask_invalid = repmat(mask_invalid, [1 3 1]);
temp_mouse_part(mask_invalid) = NaN;
Nosetip_x = mean(squeeze(temp_mouse_part(:, 1, :)), 2, 'omitnan');
Nosetip_y = mean(squeeze(temp_mouse_part(:, 2, :)), 2, 'omitnan');

clf;
hold on;
plot(Nosetip_x, Nosetip_y, '.')
plot(FoodHopperN_x, FoodHopperN_y, '.')
plot(FoodHopperS_x, FoodHopperS_y, '.')
axis equal

% Shrink to 1 point
FoodHopperN_x = median(FoodHopperN_x, 'omitnan');
FoodHopperN_y = median(FoodHopperN_y, 'omitnan');
FoodHopperS_x = median(FoodHopperS_x, 'omitnan');
FoodHopperS_y = median(FoodHopperS_y, 'omitnan');
FoodHopperC_x = mean([FoodHopperN_x, FoodHopperS_x]);
FoodHopperC_y = mean([FoodHopperN_y, FoodHopperS_y]);


%% Mask Feeding
clf;
dist_head_hopper = ( (MouseHead_x - FoodHopperC_x) .^ 2 + (MouseHead_y - FoodHopperC_y) .^ 2) .^ 0.5;
dist_nosetip_hopper_x = Nosetip_x - FoodHopperC_x;
mask_feeding = dist_head_hopper < 65 & dist_nosetip_hopper_x < 10;
% histogram(dist_head_hopper, 1000);
% histogram(dist_nosetip_hopper_x, 1000);

%% Plot data
clf;

for i_frame = (30*(17*60+40)) + (-100:100) % Need Food Hopper
% for i_frame = (30*(1*60+47)) + (-10:20) % Need Food Hopper
% for i_frame = (30*(32*60+36)) + (-200:200) % Rearing wall
% for i_frame = (30*(31*60+22)) + (-200:200) % Rear center
% for i_frame = 58680 + (1:1000)
    cla;
    hold on;s
    h_line = plot([MouseHead_x(i_frame); MouseBody_x(i_frame)], [MouseHead_y(i_frame); MouseBody_y(i_frame)], 'k-');
    h_face = plot(MouseHead_x(i_frame), MouseHead_y(i_frame), 'k^');
    h_body = plot(MouseBody_x(i_frame), MouseBody_y(i_frame), 'kx');
    if mask_feeding(i_frame)
        h_face.Color = [0 0 1];
        h_body.Color = [0 0 1];
        h_line.Color = [0 0 1];
    elseif mask_rear(i_frame)
        h_face.Color = [1 0 0];
        h_body.Color = [1 0 0];
        h_line.Color = [1 0 0];
    end
    axis equal;
    axis([0 640, 0 360]);
    set(gca, 'YDir', 'Reverse');
    pause(0.01);
end


