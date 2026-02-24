clear;
clc;

% Import data
opts1 = detectImportOptions('Jan 14.xlsx');
opts1.SelectedVariableNames = [2, 18, 21, 24, 25];
[Time, C2H4, H2O, startTimes, stopTimes] = readvars('Jan 14.xlsx', opts1);

% Ensure all time values are in datenum format
if isdatetime(Time), Time = datenum(Time); end
if isdatetime(startTimes), startTimes = datenum(startTimes); end
if isdatetime(stopTimes), stopTimes = datenum(stopTimes); end

% Initialize arrays
numIntervals = length(startTimes);
slopes = NaN(numIntervals, 1);
slopes_corrected = NaN(numIntervals, 1);
rSquaredValues = NaN(numIntervals, 1);
pValues = NaN(numIntervals, 1);
dataPointsCount = zeros(numIntervals, 1);
slopes_unc = NaN(numIntervals, 1);
midpointConcentrations = NaN(numIntervals, 1);
slope_correction_amount = NaN(numIntervals, 1);


% Leak rate constant
k_hr = 0.00556;
k_day = k_hr * 24;

% Plot setup
lineWidth = 2;
figure;
hold on;
plot(Time, C2H4, 'o', 'DisplayName', 'Raw C2H4');

for i = 1:numIntervals
    % Get interval indices
    interval_idx = Time >= startTimes(i) & Time <= stopTimes(i);

    % Check for enough data points
    if sum(interval_idx) < 3
        continue;
    end

    x_fit = Time(interval_idx);
    y_fit = C2H4(interval_idx);
    dataPointsCount(i) = numel(x_fit);

    % Linear regression
    X = [ones(length(x_fit), 1) x_fit];
    [coefficients, ~, ~, ~, stats] = regress(y_fit, X);

    slopes(i) = coefficients(2);
    rSquaredValues(i) = stats(1);
    pValues(i) = stats(3);

    % Midpoint-based leak correction
    midTime = (startTimes(i) + stopTimes(i)) / 2;
    if midTime >= min(Time) && midTime <= max(Time)
        midConc = interp1(Time, C2H4, midTime, 'linear');
        midpointConcentrations(i) = midConc;
        slopes_corrected(i) = slopes(i) + k_day * midConc;
        slope_correction_amount(i) = slopes_corrected(i) - slopes(i);
    end

    % Plot best-fit line
    fit_x = [min(x_fit), max(x_fit)];
    fit_y = coefficients(1) + coefficients(2) * fit_x;
    plot(fit_x, fit_y, '-', 'LineWidth', lineWidth, ...
        'DisplayName', ['Interval ' num2str(i)]);
end

% Compute uncertainties
for i = 1:numIntervals
    if dataPointsCount(i) > 2 && ~isnan(pValues(i))
        df = dataPointsCount(i) - 2;
        tValue = tinv(1 - pValues(i) / 2, df);
        slopes_unc(i) = abs(slopes(i) / tValue);
    end
end

% Final plot customization
hold off;
datetick('x', 'HH:mm:ss');
xlabel('Time (EDT)', 'FontSize', 14, 'FontWeight', 'bold');
ylabel('C2H4 (ppb(v))', 'FontSize', 14, 'FontWeight', 'bold');
title('Picarro Run with Leak-Corrected Slopes', 'FontSize', 16, 'FontWeight', 'bold');
ax = gca;
ax.FontSize = 12;
ax.FontWeight = 'bold';
grid on;

% Plot: Corrected vs Uncorrected Slopes
valid_idx = ~isnan(slopes) & ~isnan(slopes_corrected);
figure;
plot(slopes(valid_idx), slopes_corrected(valid_idx), 'o', ...
    'MarkerSize', 8, 'LineWidth', 1.5, 'DisplayName', 'Leak-Corrected vs Raw');
hold on;
min_val = min([slopes(valid_idx); slopes_corrected(valid_idx)]);
max_val = max([slopes(valid_idx); slopes_corrected(valid_idx)]);
plot([min_val, max_val], [min_val, max_val], 'k--', 'DisplayName', '1:1 Reference');
xlabel('Uncorrected Rate (ppb(v)/day)', 'FontSize', 14, 'FontWeight', 'bold');
ylabel('Leak-Corrected Rate (ppb(v)/day)', 'FontSize', 14, 'FontWeight', 'bold');
title('Leak-Corrected vs. Uncorrected Slopes', 'FontSize', 16, 'FontWeight', 'bold');
legend('show');
grid on;
ax = gca;
ax.FontSize = 12;
ax.FontWeight = 'bold';

% Export variables to workspace
assignin('base', 'slopes', slopes);
assignin('base', 'slopes_corrected', slopes_corrected);
assignin('base', 'slopes_unc', slopes_unc);
assignin('base', 'rSquaredValues', rSquaredValues);
assignin('base', 'midpointConcentrations', midpointConcentrations);
assignin('base', 'slope_correction_amount', slope_correction_amount);