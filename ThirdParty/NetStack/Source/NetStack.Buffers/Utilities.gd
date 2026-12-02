#  Copyright (c) 2018 Stanislav Denisov
#  Permission is hereby granted, free of charge, to any person obtaining a copy
#  of this software and associated documentation files (the "Software"), to deal
#  in the Software without restriction, including without limitation the rights
#  to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
#  copies of the Software, and to permit persons to whom the Software is
#  furnished to do so, subject to the following conditions:
#  The above copyright notice and this permission notice shall be included in all
#  copies or substantial portions of the Software.
#  THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
#  IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
#  FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
#  AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
#  LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
#  OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
#  SOFTWARE.

class_name BufferUtilities
extends RefCounted

# Selects the bucket index for a given buffer size.
# The bucket index determines which pool to use.
static func select_bucket_index(buffer_size: int) -> int:
	assert(buffer_size > 0, "Buffer size must be positive")
	
	var bits_remaining: int = (buffer_size - 1) >> 4
	var pool_index: int = 0
	
	if bits_remaining > 0xFFFF:
		bits_remaining >>= 16
		pool_index = 16
	
	if bits_remaining > 0xFF:
		bits_remaining >>= 8
		pool_index += 8
	
	if bits_remaining > 0xF:
		bits_remaining >>= 4
		pool_index += 4
	
	if bits_remaining > 0x3:
		bits_remaining >>= 2
		pool_index += 2
	
	if bits_remaining > 0x1:
		bits_remaining >>= 1
		pool_index += 1
	
	return pool_index + bits_remaining

# Returns the maximum buffer size for a given bucket index.
static func get_max_size_for_bucket(bin_index: int) -> int:
	var max_size: int = 16 << bin_index
	assert(max_size >= 0, "Max size must be non-negative")
	return max_size