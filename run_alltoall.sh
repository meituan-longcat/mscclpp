log_dir="logs"
mkdir -p ${log_dir}
rm -f "${log_dir}/alltoall.txt"

for((k=0;k<2;k++));
do
    maxBytes=4g
    mpirun --bind-to numa -np 8 ./build/test/mscclpp-test/alltoall_test_perf \
        -b 3k \
        -e ${maxBytes} \
        -G 10 \
        -n 30 \
        -w 10 \
        -f 2 \
        -k ${k} \
        --check 1\
        -o "${log_dir}/alltoall.txt"
done
