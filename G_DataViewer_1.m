clear;
clc;

opts1 = detectImportOptions('Feb 01.xlsx');
opts1.SelectedVariableNames = [2, 18, 21]; 
[Time, C2H4, H2O] = readvars('Feb 01.xlsx', opts1);

% Plot individual data points
figure(1)         
scatter(Time, C2H4);
datetick('x', 'HH:mm:ss');
xlabel('Time (EDT)');
ylabel('C2H4 (ppb(v))');
title('Picarro Run');


