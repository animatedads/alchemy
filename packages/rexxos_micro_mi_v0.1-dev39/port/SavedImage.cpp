#include "SavedImage.hpp"
namespace umi {
namespace { SavedImageView bound{}; }
bool inspect_saved_image(const void *bytes,size_t length,SavedImageView &out) {
    out={};
    if(!bytes || length<=8 || length>64UL*1024*1024) return false;
    auto p=static_cast<const uint8_t*>(bytes);
    uint64_t total=0;
    for(unsigned i=0;i<8;++i) total|=uint64_t(p[i])<<(8*i);
    if(total!=length) return false;
    out={p+8,length-8,length}; return true;
}
bool bind_saved_image(const void *bytes,size_t length) {
    if(bound.body) return false;
    return inspect_saved_image(bytes,length,bound);
}
bool get_saved_image(SavedImageView &out) { out=bound; return out.body!=nullptr; }
bool copy_saved_image(const SavedImageView &view,void *target,size_t cap) {
    if(!view.body || !target || !view.body_size || view.file_size<8 || view.file_size-8!=view.body_size || cap<view.body_size) return false;
    auto p=static_cast<uint8_t*>(target);
    for(size_t i=0;i<view.body_size;++i) p[i]=view.body[i];
    return true;
}
}
