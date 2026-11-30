Historical performance reports; see README.md in this directory.
The reported measurements and tools apply to older releases only.

msr performance on different platforms differs due to several important factors :
(1) Implementations of STL and BOOST on different platforms are different.
(2) Outputting used std::cout which is much slower than fprintf/printf.
(3) BOOST regex performance.
