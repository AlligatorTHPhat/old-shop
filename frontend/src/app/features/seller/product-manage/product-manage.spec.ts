import { ComponentFixture, TestBed } from '@angular/core/testing';
import { HttpEventType, provideHttpClient } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { vi } from 'vitest';
import { environment } from '../../../../environments/environment';
import { UIService } from '../../../core/services/ui.service';
import { ProductManageComponent } from './product-manage';

describe('Seller product video submission', () => {
  const base = `${environment.apiUrl}/products`;
  const existing = {
    product_id: 42, title: 'Máy ảnh', category_id: 1, price: 1000, quantity: 1,
    video_url: '/media/videos/products/42/aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa.mp4',
  };
  let http: HttpTestingController;
  let component: ProductManageComponent;
  let fixture: ComponentFixture<ProductManageComponent>;
  const showError = vi.fn();

  beforeEach(() => {
    showError.mockClear();
    TestBed.configureTestingModule({
      imports: [ProductManageComponent],
      providers: [provideHttpClient(), provideHttpClientTesting(), { provide: UIService, useValue: { showError } }],
    });
    fixture = TestBed.createComponent(ProductManageComponent);
    component = fixture.componentInstance;
    http = TestBed.inject(HttpTestingController);
    fixture.detectChanges();
    http.expectOne(`${base}/seller/my-products`).flush([]);
    http.expectOne(`${environment.apiUrl}/categories`).flush([]);
  });

  afterEach(() => {
    http.verify();
    vi.unstubAllGlobals();
  });

  function prepareAnnotatedListing() {
    vi.stubGlobal('URL', class extends URL {
      static override createObjectURL = vi.fn(() => 'blob:preview');
      static override revokeObjectURL = vi.fn();
    });
    component.openModal();
    component.productForm.patchValue({ title: 'Máy tính', category_id: 1, price: 1000, quantity: 1 });
    component.onFileSelected({ target: { files: [
      new File(['first'], 'front.png', { type: 'image/png' }),
      new File(['second'], 'back.png', { type: 'image/png' }),
    ] } });
    component.uploadAnnotations[0].caption = '  Máy tính đời mới X  ';
    component.uploadAnnotations[1].description = '  Mặt sau có vết trầy  ';
  }

  const createdWithImages = { ...existing, product_images: [
    { image_id: 92, display_order: 1, image_url: '/media/products/back.png' },
    { image_id: 91, display_order: 0, image_url: '/media/products/front.png' },
  ] };

  it('renders upload annotation inputs and saves against the server image IDs before closing', async () => {
    prepareAnnotatedListing();
    fixture.changeDetectorRef.markForCheck();
    await fixture.whenStable();
    expect(fixture.nativeElement.querySelectorAll('input[id^="upload-caption-"]').length).toBe(2);
    expect(fixture.nativeElement.querySelector('#upload-caption-0').value).toContain('Máy tính đời mới X');
    expect(fixture.nativeElement.querySelector('#upload-description-1').value).toContain('Mặt sau có vết trầy');
    component.onSubmit();
    http.expectOne(base).flush(createdWithImages);
    expect(component.showModal).toBe(true);
    expect(component.isSubmitting).toBe(true);
    const save = http.expectOne(`${base}/42/images/metadata`);
    expect(save.request.body).toEqual([
      { image_id: 91, caption: 'Máy tính đời mới X', description: null },
      { image_id: 92, caption: null, description: 'Mặt sau có vết trầy' },
    ]);
    save.flush({ message: 'Đã lưu' });
    expect(component.showModal).toBe(false);
    expect(URL.revokeObjectURL).toHaveBeenCalledTimes(2);
    http.expectOne(`${base}/seller/my-products`).flush([]);
  });

  it('retries metadata on the created listing without uploading or creating another product', () => {
    prepareAnnotatedListing();
    component.onSubmit();
    http.expectOne(base).flush(createdWithImages);
    http.expectOne(`${base}/42/images/metadata`).flush({ detail: 'Mongo offline' }, { status: 503, statusText: 'Unavailable' });
    expect(component.showModal).toBe(true);
    expect(component.isSubmitting).toBe(false);
    expect(component.uploadAnnotations[0].caption).toContain('Máy tính');
    expect(component.createdListing?.product_id).toBe(42);
    component.onSubmit();
    http.expectNone(base);
    http.expectOne(`${base}/42/images/metadata`).flush({ message: 'Đã lưu' });
    http.expectOne(`${base}/seller/my-products`).flush([]);
  });

  it('clears old annotations and releases previews when files are replaced', () => {
    prepareAnnotatedListing();
    component.onFileSelected({ target: { files: [new File(['new'], 'other.png')] } });
    expect(URL.revokeObjectURL).toHaveBeenCalledTimes(2);
    expect(component.uploadAnnotations).toEqual([{ preview: 'blob:preview', caption: '', description: '' }]);
    component.ngOnDestroy();
    expect(URL.revokeObjectURL).toHaveBeenCalledTimes(3);
  });

  it('allows annotations when ETL has not created the Mongo document yet', () => {
    component.editImageMetadata(existing);
    http.expectOne(`${base}/42`).flush({ image_metadata_status: 'missing', product_images: [
      { image_id: 21, image_url: '/media/products/front.png' },
    ] });
    component.imageMetadata[0].caption = 'Mặt trước';
    component.saveImageMetadata();
    http.expectOne(`${base}/42/images/metadata`).flush({ message: 'Đã lưu' });
    expect(component.imageMetadataProductId).toBeNull();
  });

  it('creates a listing with a Drive link and omits empty optional numeric fields', () => {
    component.openModal();
    component.productForm.patchValue({ title: 'Máy ảnh', category_id: 1, price: 1000, quantity: 1,
      video_url: 'https://drive.google.com/file/d/abcdefghijk/view' });
    component.selectedFiles = [new File(['photo'], 'photo.png', { type: 'image/png' })];
    component.changeVideoMode('link');
    component.onSubmit();
    const request = http.expectOne(base);
    const body = request.request.body as FormData;
    expect(body.get('video_url')).toContain('drive.google.com');
    expect(body.has('video_file')).toBe(false);
    expect(body.has('weight_grams')).toBe(false);
    request.flush(existing);
    http.expectOne(`${base}/seller/my-products`).flush([]);
  });

  it('sends an MP4 and listing fields together and waits for the server response after upload', () => {
    component.openModal(existing);
    component.selectedVideo = new File(['video'], 'movie.mp4', { type: 'video/mp4' });
    component.onSubmit();
    const request = http.expectOne(`${base}/42/listing`);
    const body = request.request.body as FormData;
    expect(body.get('video_file')).toBe(component.selectedVideo);
    expect(JSON.parse(body.get('details') as string).video_url).toBeUndefined();
    request.event({ type: HttpEventType.UploadProgress, loaded: 5, total: 5 });
    expect(component.uploadProgress).toBe(100);
    expect(component.isSubmitting).toBe(true);
    request.flush(existing);
    expect(component.showModal).toBe(false);
    http.expectOne(`${base}/seller/my-products`).flush([]);
  });

  it('keeps an existing upload when editing other fields, and uses null for explicit removal', () => {
    component.openModal(existing);
    component.onSubmit();
    let request = http.expectOne(`${base}/42/listing`);
    expect(JSON.parse(request.request.body.get('details')).video_url).toBeUndefined();
    request.flush(existing);
    http.expectOne(`${base}/seller/my-products`).flush([]);

    component.openModal(existing);
    component.changeVideoMode('none');
    component.onSubmit();
    request = http.expectOne(`${base}/42/listing`);
    expect(JSON.parse(request.request.body.get('details')).video_url).toBeNull();
    request.flush({ ...existing, video_url: null });
    http.expectOne(`${base}/seller/my-products`).flush([]);
  });

  it('retains the form and selected upload after server validation fails', () => {
    component.openModal(existing);
    const file = new File(['video'], 'movie.mp4', { type: 'video/mp4' });
    component.selectedVideo = file;
    component.onSubmit();
    http.expectOne(`${base}/42/listing`).flush({ detail: 'Video không hợp lệ' }, { status: 400, statusText: 'Bad Request' });
    expect(component.showModal).toBe(true);
    expect(component.selectedVideo).toBe(file);
    expect(component.isSubmitting).toBe(false);
    expect(showError).toHaveBeenCalledWith('Video không hợp lệ', 'Không thể lưu sản phẩm');
  });

  it('loads and saves image descriptions separately from listing fields', () => {
    component.editImageMetadata(existing);
    http.expectOne(`${base}/42`).flush({ image_metadata_status: 'available', product_images: [
      { image_id: 21, image_url: '/media/products/camera.png', caption: 'Mặt sau', description: 'Có vết trầy' }
    ] });
    expect(component.imageMetadata[0].description).toBe('Có vết trầy');
    component.imageMetadata[0].caption = '  Mặt trước  ';
    component.saveImageMetadata();
    const request = http.expectOne(`${base}/42/images/metadata`);
    expect(request.request.method).toBe('PUT');
    expect(request.request.body).toEqual([{ image_id: 21, caption: 'Mặt trước', description: 'Có vết trầy' }]);
    request.flush({ message: 'Đã lưu' });
    expect(component.imageMetadataProductId).toBeNull();
  });

  it('keeps annotations for retry when Mongo is unavailable', () => {
    component.editImageMetadata(existing);
    http.expectOne(`${base}/42`).flush({ image_metadata_status: 'available', product_images: [
      { image_id: 21, image_url: '/media/products/camera.png', caption: 'Mặt sau' }
    ] });
    component.saveImageMetadata();
    http.expectOne(`${base}/42/images/metadata`).flush({ detail: 'Kho metadata tạm ngừng' }, { status: 503, statusText: 'Unavailable' });
    expect(component.imageMetadataProductId).toBe(42);
    expect(component.imageMetadata[0].caption).toBe('Mặt sau');
    expect(component.savingImageMetadata).toBe(false);
    expect(showError).toHaveBeenCalledWith('Kho metadata tạm ngừng');
  });

  it('prevents overwriting metadata when the read failed', () => {
    component.editImageMetadata(existing);
    http.expectOne(`${base}/42`).flush({ image_metadata_status: 'unavailable', product_images: [] });
    component.saveImageMetadata();
    http.expectNone(`${base}/42/images/metadata`);
  });

});
