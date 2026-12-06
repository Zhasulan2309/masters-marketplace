package kz.marketplace.orders;

import jakarta.validation.Valid;
import java.util.List;
import java.util.UUID;
import kz.marketplace.common.PageResponse;
import kz.marketplace.orders.OrderDtos.BidDto;
import kz.marketplace.orders.OrderDtos.BidInput;
import kz.marketplace.orders.OrderDtos.CancelInput;
import kz.marketplace.orders.OrderDtos.OrderDto;
import kz.marketplace.orders.OrderDtos.OrderInput;
import kz.marketplace.security.AuthPrincipal;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/v1")
public class OrderController {

    private final OrderService service;

    public OrderController(OrderService service) {
        this.service = service;
    }

    @PostMapping("/orders")
    @ResponseStatus(HttpStatus.CREATED)
    public OrderDto create(@AuthenticationPrincipal AuthPrincipal p, @Valid @RequestBody OrderInput body) {
        return service.create(p.userId(), body);
    }

    @GetMapping("/orders")
    public PageResponse<OrderDto> mine(@AuthenticationPrincipal AuthPrincipal p,
                                       @RequestParam(defaultValue = "client") String as,
                                       @RequestParam(required = false) String status,
                                       @RequestParam(defaultValue = "0") int page,
                                       @RequestParam(defaultValue = "20") int size) {
        return service.mine(p.userId(), "specialist".equals(as), status, page, size);
    }

    @GetMapping("/orders/feed")
    public PageResponse<OrderDto> feed(@AuthenticationPrincipal AuthPrincipal p,
                                       @RequestParam(required = false) Integer categoryId,
                                       @RequestParam(defaultValue = "0") int page,
                                       @RequestParam(defaultValue = "20") int size) {
        return service.feed(p.userId(), categoryId, page, size);
    }

    @GetMapping("/orders/{id}")
    public OrderDto get(@AuthenticationPrincipal AuthPrincipal p, @PathVariable UUID id) {
        return service.get(p.userId(), p.roles(), id);
    }

    @PostMapping("/orders/{id}/cancel")
    public OrderDto cancel(@AuthenticationPrincipal AuthPrincipal p, @PathVariable UUID id,
                           @Valid @RequestBody(required = false) CancelInput body) {
        return service.cancel(p.userId(), id, body == null ? null : body.reason());
    }

    @PostMapping("/orders/{id}/bids")
    @ResponseStatus(HttpStatus.CREATED)
    public BidDto placeBid(@AuthenticationPrincipal AuthPrincipal p, @PathVariable UUID id,
                           @Valid @RequestBody BidInput body) {
        return service.placeBid(p.userId(), id, body);
    }

    @GetMapping("/orders/{id}/bids")
    public List<BidDto> bids(@AuthenticationPrincipal AuthPrincipal p, @PathVariable UUID id) {
        return service.bidsForOrder(p.userId(), id);
    }

    @GetMapping("/bids/mine")
    public PageResponse<BidDto> myBids(@AuthenticationPrincipal AuthPrincipal p,
                                       @RequestParam(defaultValue = "0") int page,
                                       @RequestParam(defaultValue = "20") int size) {
        return service.myBids(p.userId(), page, size);
    }

    @PostMapping("/bids/{id}/accept")
    public OrderDto accept(@AuthenticationPrincipal AuthPrincipal p, @PathVariable UUID id) {
        return service.acceptBid(p.userId(), id);
    }

    @PostMapping("/bids/{id}/withdraw")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void withdraw(@AuthenticationPrincipal AuthPrincipal p, @PathVariable UUID id) {
        service.withdrawBid(p.userId(), id);
    }
}
