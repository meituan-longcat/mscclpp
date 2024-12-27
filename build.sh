mkdir -p build

cd build

cmake -DBUILD_PYTHON_BINDINGS=OFF -DCMAKE_BUILD_TYPE=Release -DIBVERBS_ROOT_DIR=/home/lifengcun/rdma-core/build/ ..

make -j
