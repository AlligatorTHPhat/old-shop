import { Component, OnInit, OnDestroy, inject, ChangeDetectorRef } from '@angular/core';
import { CommonModule } from '@angular/common';
import { HttpClient, HttpEventType } from '@angular/common/http';
import { FormsModule, ReactiveFormsModule, FormBuilder, FormGroup, Validators } from '@angular/forms';
import { environment } from '../../../../environments/environment';
import { UIService } from '../../../core/services/ui.service';
import { mediaUrl } from '../../../core/utils/media-url';
import { ProductVideoComponent } from '../../../shared/components/product-video/product-video';
import { Product } from '../../../core/models';

interface UploadAnnotation {
  preview: string;
  caption: string;
  description: string;
}

declare var bootstrap: any;

@Component({
  selector: 'app-product-manage',
  standalone: true,
  imports: [CommonModule, FormsModule, ReactiveFormsModule, ProductVideoComponent],
  templateUrl: './product-manage.html',
  styleUrl: './product-manage.scss'
})
export class ProductManageComponent implements OnInit, OnDestroy {
  private http = inject(HttpClient);
  private fb = inject(FormBuilder);
  private uiService = inject(UIService);
  private cdr = inject(ChangeDetectorRef);
  private apiUrl = environment.apiUrl;

  Math = Math;

  imageMetadataProductId: number | null = null;
  imageMetadata: { image_id: number; image_url: string; caption: string; description: string }[] = [];
  imageMetadataStatus = '';
  savingImageMetadata = false;

  editImageMetadata(product: any) {
    this.imageMetadataProductId = product.product_id;
    this.imageMetadata = [];
    this.imageMetadataStatus = 'loading';
    this.http.get<any>(`${this.apiUrl}/products/${product.product_id}`).subscribe({
      next: data => {
        if (this.imageMetadataProductId !== product.product_id) return;
        this.imageMetadata = data.product_images.map((image: any) => ({
          image_id: image.image_id, image_url: image.image_url,
          caption: image.caption || '', description: image.description || ''
        }));
        this.imageMetadataStatus = data.image_metadata_status;
        this.cdr.detectChanges();
      },
      error: () => {
        if (this.imageMetadataProductId !== product.product_id) return;
        this.imageMetadataStatus = 'unavailable';
        this.cdr.detectChanges();
      }
    });
  }

  imagePreview(url: string) { return mediaUrl(url, 'assets/placeholder.jpg'); }

  saveImageMetadata() {
    if (this.savingImageMetadata || !['available', 'missing'].includes(this.imageMetadataStatus)) return;
    this.savingImageMetadata = true;
    const body = this.imageMetadata.map(({ image_id, caption, description }) => ({
      image_id, caption: caption.trim() || null, description: description.trim() || null
    }));
    this.http.put(`${this.apiUrl}/products/${this.imageMetadataProductId}/images/metadata`, body).subscribe({
      next: () => {
        this.savingImageMetadata = false;
        this.imageMetadataProductId = null;
        this.cdr.detectChanges();
      },
      error: err => {
        this.savingImageMetadata = false;
        this.uiService.showError(typeof err.error?.detail === 'string' ? err.error.detail : 'Không thể lưu mô tả ảnh.');
        this.cdr.detectChanges();
      }
    });
  }

  products: any[] = [];
  categories: any[] = [];
  productForm!: FormGroup;
  selectedFiles: File[] = [];
  uploadAnnotations: UploadAnnotation[] = [];
  createdListing: Product | null = null;
  videoMode: 'none' | 'link' | 'upload' = 'none';
  selectedVideo: File | null = null;
  existingVideoUrl: string | null = null;
  uploadProgress: number | null = null;
  readonly maxVideoBytes = 50 * 1024 * 1024;
  
  currentStatus = 0;
  currentPage = 1;
  pageSize = 5;
  totalItems: number = 0;

  showModal = false;
  isEditMode = false;
  editingProductId: number | null = null;
  isSubmitting = false;
  isUpdatingStatus = false;

  showConfirmModal = false;
  confirmProduct: any = null;
  confirmTargetStatus: number = 0;

  showRejectModal = false;
  currentRejectReason = '';

  ngOnInit() {
    this.initForm();
    this.loadProducts();
    this.loadCategories();
  }

  initForm() {
    this.productForm = this.fb.group({
      title: ['', [Validators.required, Validators.maxLength(255)]],
      description: [''],
      category_id: ['', Validators.required],
      price: ['', [Validators.required, Validators.min(1)]],
      quantity: ['', [Validators.required, Validators.min(1)]],
      video_url: [''],
      weight_grams: [''],
      d: [''], r: [''], c: [''],
      condition_rating: ['8', [Validators.required, Validators.min(1), Validators.max(10)]],
      warranty_months: ['0', Validators.min(0)],
      transfer_method: ['1', Validators.required]
    });
  }

  onNumericInput(event: any, controlName: string) {
    let rawValue = event.target.value.replace(/[^0-9]/g, '');
    this.productForm.patchValue({ [controlName]: rawValue }, { emitEvent: false });
    event.target.value = rawValue;
  }

  allowOnlyNumbers(event: KeyboardEvent): boolean {
    const charCode = (event.which) ? event.which : event.keyCode;
    if (charCode > 31 && (charCode < 48 || charCode > 57)) {
      event.preventDefault();
      return false;
    }
    return true;
  }

  onPriceInput(event: any) {
    const rawValue = event.target.value.replace(/\D/g, '');
    this.productForm.patchValue({ price: rawValue }, { emitEvent: false });
    event.target.value = rawValue ? parseInt(rawValue, 10).toLocaleString('vi-VN') : '';
  }

  get displayPrice(): string {
    const price = this.productForm.get('price')?.value;
    return price ? parseInt(price, 10).toLocaleString('vi-VN') : '';
  }

  loadProducts() {
    this.http.get<any[]>(`${this.apiUrl}/products/seller/my-products`).subscribe({
      next: (data) => {
        this.products = data;
        this.updateTotal();
        this.cdr.detectChanges();
      }
    });
  }

  loadCategories() {
    this.http.get<any[]>(`${this.apiUrl}/categories`).subscribe({
      next: (data) => {
        this.categories = data;
        this.cdr.detectChanges();
      }
    });
  }

  getPrimaryImage(product: any): string {
    const primaryImage = product.product_images?.find((img: any) => img.is_primary);
    const raw = primaryImage ? primaryImage.image_url : (product.product_images?.[0]?.image_url || '');
    return mediaUrl(raw, 'assets/placeholder.jpg');
  }

  get filteredProducts() {
    return this.products.filter(p => p.status === this.currentStatus);
  }

  get pagedProducts() {
    const start = (this.currentPage - 1) * this.pageSize;
    return this.filteredProducts.slice(start, start + this.pageSize);
  }

  get totalPages(): number {
    return Math.ceil(this.filteredProducts.length / this.pageSize) || 1;
  }

  get visiblePages(): number[] {
    const pages: number[] = [];
    const total = this.totalPages;
    const current = this.currentPage;

    let start = Math.max(1, current - 1);
    let end = Math.min(total, current + 1);

    if (current === 1) end = Math.min(total, 3);
    if (current === total) start = Math.max(1, total - 2);

    for (let i = start; i <= end; i++) {
      pages.push(i);
    }
    return pages;
  }

  goToPage(page: number) {
    if (page >= 1 && page <= this.totalPages) {
      this.currentPage = page;
    }
  }

  updateTotal() {
    this.totalItems = this.filteredProducts.length;
  }

  switchTab(s: number) {
    this.currentStatus = s;
    this.currentPage = 1;
    this.updateTotal();
    this.cdr.detectChanges();
  }

  getStatusBadge(status: number): { class: string, label: string } {
    switch (status) {
      case 0: return { class: 'custom-badge badge-warning', label: 'CHỜ DUYỆT' };
      case 1: return { class: 'custom-badge badge-success', label: 'ĐÃ DUYỆT' };
      case 2: return { class: 'custom-badge badge-danger', label: 'TỪ CHỐI' };
      case 3: return { class: 'custom-badge badge-secondary', label: 'ĐÃ THU HỒI' };
      default: return { class: 'custom-badge badge-secondary', label: 'KHÔNG RÕ' };
    }
  }

  viewRejectReason(product: any) {
    this.currentRejectReason = product.reject_reason || 'Quản trị viên không cung cấp lý do cụ thể.';
    this.showRejectModal = true;
  }

  closeRejectModal() {
    this.showRejectModal = false;
    this.currentRejectReason = '';
  }

  openModal(p?: any) {
    this.isEditMode = !!p;
    this.editingProductId = p ? p.product_id : null;
    this.isSubmitting = false;
    this.clearUploadPreviews();
    this.selectedFiles = [];
    this.createdListing = null;
    this.productForm.enable();
    this.selectedVideo = null;
    this.uploadProgress = null;
    this.existingVideoUrl = p?.video_url || null;
    this.videoMode = this.existingVideoUrl?.startsWith('/media/videos/products/')
      ? 'upload' : this.existingVideoUrl ? 'link' : 'none';
    this.productForm.reset({ condition_rating: '8', warranty_months: '0', transfer_method: '1' });

    const fileInput = document.getElementById('fileUpload') as HTMLInputElement;
    if (fileInput) fileInput.value = ''; 

    if (p) {
      const patchData = { ...p };
      if (p.dimensions && typeof p.dimensions === 'string' && p.dimensions.includes('x')) {
        const parts = p.dimensions.split('x');
        patchData.d = parts[0];
        patchData.r = parts[1];
        patchData.c = parts[2];
      }
      this.productForm.patchValue(patchData);
    } else {
      this.productForm.reset({ condition_rating: '8', warranty_months: '0', transfer_method: '1' });
      this.selectedFiles = [];
    }
    this.showModal = true;
  }

  onFileSelected(event: any) {
    if (this.isSubmitting || this.createdListing) return;
    const files: File[] = Array.from(event.target.files || []);
    if (files.length > 20) {
      event.target.value = '';
      this.uiService.showError('Chọn tối đa 20 ảnh cho mỗi sản phẩm.');
      return;
    }
    this.clearUploadPreviews();
    this.selectedFiles = files;
    this.uploadAnnotations = files.map(file => ({
      preview: URL.createObjectURL(file), caption: '', description: ''
    }));
  }

  private clearUploadPreviews() {
    this.uploadAnnotations.forEach(image => URL.revokeObjectURL(image.preview));
    this.uploadAnnotations = [];
  }

  ngOnDestroy() {
    this.clearUploadPreviews();
  }

  changeVideoMode(value: 'none' | 'link' | 'upload') {
    this.videoMode = value;
    this.selectedVideo = null;
    if (value === 'link' && this.productForm.value.video_url?.startsWith('/media/')) {
      this.productForm.patchValue({ video_url: '' });
    }
  }

  onVideoSelected(event: Event) {
    const input = event.target as HTMLInputElement;
    const file = input.files?.[0];
    this.selectedVideo = null;
    if (!file) return;
    if (!file.name.toLowerCase().endsWith('.mp4') || file.size > this.maxVideoBytes || file.size === 0) {
      input.value = '';
      this.uiService.showError('Chọn file MP4 có dung lượng từ 1 byte đến 50 MB.', 'Video không hợp lệ');
      return;
    }
    this.selectedVideo = file;
  }

  onSubmit() {
    if (this.isSubmitting) return;
    if (this.createdListing) {
      this.saveCreatedImageMetadata();
      return;
    }
    if (this.productForm.invalid) {
      this.productForm.markAllAsTouched();
      this.uiService.showError('Vui lòng điền đầy đủ các thông tin bắt buộc.', 'Thiếu thông tin');
      return;
    }
    if (!this.isEditMode && this.selectedFiles.length === 0) {
      this.uiService.showError('Vui lòng chọn ít nhất 1 hình ảnh.', 'Thiếu hình ảnh');
      return;
    }

    if (this.videoMode === 'upload' && !this.selectedVideo && !this.existingVideoUrl?.startsWith('/media/videos/products/')) {
      this.uiService.showError('Vui lòng chọn file MP4.', 'Thiếu video');
      return;
    }
    if (this.videoMode === 'link' && !this.productForm.value.video_url?.trim()) {
      this.uiService.showError('Vui lòng nhập liên kết Google Drive hoặc YouTube.', 'Thiếu liên kết video');
      return;
    }
    this.isSubmitting = true;
    this.uploadProgress = null;
    const formData = new FormData();
    const formValue = this.productForm.value;
    const dimensions = `${formValue.d || 0}x${formValue.r || 0}x${formValue.c || 0}`;
    
    const details: Record<string, any> = { ...formValue, dimensions };
    ['d', 'r', 'c', 'video_url'].forEach(key => delete details[key]);
    Object.keys(details).forEach(key => {
      if (details[key] === '' || details[key] === null || details[key] === undefined) delete details[key];
    });
    if (this.videoMode === 'link') details['video_url'] = formValue.video_url.trim();
    else if (this.videoMode === 'none') details['video_url'] = null;

    if (this.isEditMode) {
      formData.append('details', JSON.stringify(details));
    } else {
      Object.keys(details).forEach(key => {
        if (details[key] !== null) formData.append(key, String(details[key]));
      });
      this.selectedFiles.forEach(file => formData.append('files', file));
    }
    if (this.videoMode === 'upload' && this.selectedVideo) formData.append('video_file', this.selectedVideo);

    const options = { observe: 'events' as const, reportProgress: true };
    const obs = this.isEditMode
      ? this.http.put(`${this.apiUrl}/products/${this.editingProductId}/listing`, formData, options)
      : this.http.post(`${this.apiUrl}/products`, formData, options);

    obs.subscribe({
      next: (event) => {
        if (event.type === HttpEventType.UploadProgress) {
          this.uploadProgress = event.total ? Math.round(100 * event.loaded / event.total) : null;
          this.cdr.detectChanges();
        }
        if (event.type !== HttpEventType.Response) return;
        if (!this.isEditMode && this.uploadAnnotations.some(image => image.caption.trim() || image.description.trim())) {
          this.createdListing = event.body as Product;
          this.productForm.disable();
          this.saveCreatedImageMetadata();
        } else {
          this.finishSubmission();
        }
      },
      error: (err) => {
        this.isSubmitting = false;
        const detail = err.error?.detail;
        const message = err.status === 413 ? 'Tổng dung lượng ảnh và video vượt giới hạn của máy chủ.'
          : typeof detail === 'string' ? detail : err.error?.message || 'Không thể lưu sản phẩm. Vui lòng kiểm tra thông tin và thử lại.';
        this.uiService.showError(message, 'Không thể lưu sản phẩm');
        this.cdr.detectChanges();
      }
    });
  }

  private saveCreatedImageMetadata() {
    const product = this.createdListing;
    if (!product) return;
    const images = [...(product.product_images || [])].sort((a, b) =>
      a.display_order - b.display_order || a.image_id - b.image_id);
    if (images.length !== this.selectedFiles.length) {
      this.isSubmitting = false;
      this.uiService.showError('Sản phẩm đã được tạo nhưng danh sách ảnh chưa đầy đủ. Mở Mô tả ảnh trong danh sách sản phẩm để bổ sung.', 'Chưa lưu mô tả ảnh');
      this.cdr.detectChanges();
      return;
    }
    const entries = images.map((image, index) => ({
      image_id: image.image_id,
      caption: this.uploadAnnotations[index]?.caption.trim() || null,
      description: this.uploadAnnotations[index]?.description.trim() || null,
    }));
    this.isSubmitting = true;
    this.http.put(`${this.apiUrl}/products/${product.product_id}/images/metadata`, entries).subscribe({
      next: () => this.finishSubmission(),
      error: err => {
        this.isSubmitting = false;
        const detail = typeof err.error?.detail === 'string' ? err.error.detail : 'Kho metadata ảnh đang tạm thời không khả dụng.';
        this.uiService.showError(`${detail} Sản phẩm đã được tạo; bấm Lưu mô tả ảnh để thử lại.`, 'Chưa lưu mô tả ảnh');
        this.cdr.detectChanges();
      }
    });
  }

  private finishSubmission() {
    this.isSubmitting = false;
    this.createdListing = null;
    this.closeModal();
    this.loadProducts();
    this.cdr.detectChanges();
  }

  openConfirmModal(product: any, newStatus: number) {
    this.confirmProduct = product;
    this.confirmTargetStatus = newStatus;
    this.showConfirmModal = true;
  }

  closeConfirmModal() {
    this.showConfirmModal = false;
    this.confirmProduct = null;
  }

  confirmUpdateStatus() {
    if (!this.confirmProduct || this.isUpdatingStatus) return;
    this.isUpdatingStatus = true;
    
    this.http.patch(`${this.apiUrl}/products/${this.confirmProduct.product_id}/status`, { new_status: this.confirmTargetStatus }).subscribe({
      next: () => {
        this.isUpdatingStatus = false;
        this.closeConfirmModal();
        this.loadProducts();
      },
      error: () => {
        this.isUpdatingStatus = false;
        this.closeConfirmModal();
        this.uiService.showError('Không thể cập nhật lúc này', 'Lỗi');
        this.cdr.detectChanges();
      }
    });
  }

  closeModal() {
    if (this.isSubmitting) return;
    this.showModal = false;
    this.isSubmitting = false;
    this.clearUploadPreviews();
    if (this.createdListing) this.loadProducts();
    this.createdListing = null;
  }
}
