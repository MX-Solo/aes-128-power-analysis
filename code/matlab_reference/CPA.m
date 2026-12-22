clear all;
num_keys = 256;
cnt =1;
max_peaks = zeros(16,num_keys);
end_step = 9000;
st_step  = 3000;
len_step = 3000;

for t_len = st_step:len_step:end_step

    trace = load('traces.mat');
    trace = trace.traces;
    trace_unq = single((trace));
    trace_unq = trace_unq(1:t_len,:);
    
    trace_num = size(trace_unq,1);
    trace_len = size(trace_unq,2);
    
    for sbox_number =16:1:16
	
        H_all  = load(sprintf('H_all%d.mat',sbox_number));
        H_all = H_all.H_all(1:t_len,:);
        [t_len,sbox_number]
		
        p = abs(corr(H_all,trace_unq));
%         plot(p(sbox_number+1,:));
        max_peaks(sbox_number,:) = max(p,[],2)';
        [value, numberKey] = max(max_peaks(sbox_number,:));
        solvedKey(1, sbox_number) = numberKey-1;
    end
    
end
