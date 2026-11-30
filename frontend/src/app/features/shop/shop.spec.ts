import { testProviders } from '../../../testing/providers';
import { ComponentFixture, TestBed } from '@angular/core/testing';
import { HttpTestingController } from '@angular/common/http/testing';

import { ShopComponent } from './shop';

describe('ShopComponent', () => {
  let component: ShopComponent;
  let fixture: ComponentFixture<ShopComponent>;

  beforeEach(async () => {
    await TestBed.configureTestingModule({
      providers: testProviders,
      imports: [ShopComponent],
    }).compileComponents();

    fixture = TestBed.createComponent(ShopComponent);
    component = fixture.componentInstance;
    await fixture.whenStable();
  });

  it('should create', () => {
    expect(component).toBeTruthy();
  });

  it('shows matching images and follows the server cursor', () => {
    const http = TestBed.inject(HttpTestingController);
    component.searchQuery = 'alphaonly';
    component.graphImageSearch = true;
    component.onSearch();
    const first = http.expectOne(req => req.url.endsWith('/images/search'));
    expect(first.request.params.get('q')).toBe('alphaonly');
    const image = { image_id: 9, product_id: 5, image_url: '/media/9.jpg', caption: 'Ảnh riêng' };
    first.flush({ items: [image], next_cursor: 'cursor-signed' });
    expect(component.matchedImages).toEqual([image]);
    const result = fixture.nativeElement.querySelector('section[aria-label="Kết quả tìm ảnh"]');
    expect(result.querySelector('img').getAttribute('src')).toContain('/media/9.jpg');
    expect(result.querySelector('a').getAttribute('href')).toBe('/shop/product/5');
    expect(result.textContent).toContain('Ảnh riêng');
    expect(fixture.nativeElement.querySelector('nav[aria-label="Product pagination"]')).toBeNull();
    component.runImageSearch(true);
    const next = http.expectOne(req => req.url.endsWith('/images/search'));
    expect(next.request.params.get('cursor')).toBe('cursor-signed');
    next.flush({ items: [], next_cursor: null });
    expect(component.matchedImages).toEqual([image]);
    expect(component.imageSearchCursor).toBeNull();
  });

  it('searches when the image mode checkbox is enabled and renders an empty result message', async () => {
    const http = TestBed.inject(HttpTestingController);
    const input: HTMLInputElement = fixture.nativeElement.querySelector('#shop-searchquery');
    input.value = 'đời';
    input.dispatchEvent(new Event('input'));
    await fixture.whenStable();
    const checkbox: HTMLInputElement = fixture.nativeElement.querySelector('#graph-image-search');
    checkbox.click();
    const request = http.expectOne(req => req.url.endsWith('/images/search'));
    expect(request.request.params.get('q')).toBe('đời');
    request.flush({ items: [], next_cursor: null });
    const result = fixture.nativeElement.querySelector('section[aria-label="Kết quả tìm ảnh"]');
    expect(result.textContent).toContain('Không tìm thấy ảnh phù hợp');
  });

  it('ignores a pending image response after leaving image mode', () => {
    const http = TestBed.inject(HttpTestingController);
    component.searchQuery = 'alpha';
    component.onGraphImageSearchChange(true);
    const request = http.expectOne(req => req.url.endsWith('/images/search'));
    component.onGraphImageSearchChange(false);
    request.flush({ items: [{ image_id: 1, product_id: 5, image_url: '/media/1.jpg' }], next_cursor: 'old-cursor' });
    expect(component.matchedImages).toEqual([]);
    expect(component.imageSearchCursor).toBeNull();
    expect(component.loadingImages).toBe(false);
  });

  it('displays an error when the image search service is unavailable', () => {
    const http = TestBed.inject(HttpTestingController);
    component.searchQuery = 'mô tả';
    component.runImageSearch();
    http.expectOne(req => req.url.endsWith('/images/search')).flush({}, { status: 503, statusText: 'Unavailable' });
    expect(component.loadingImages).toBe(false);
    expect(component.imageSearchError).toContain('chưa khả dụng');
  });
});
